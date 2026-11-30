// Turns an uploaded resume (PDF or Word .docx) into plain text so the
// candidate does not have to paste it by hand.
import { extractText, getDocumentProxy } from "npm:unpdf@2.1.0";
import { strFromU8, unzipSync } from "npm:fflate@0.8.3";

/// Largest upload accepted, before base64 encoding.
export const MAX_RESUME_BYTES = 5 * 1024 * 1024;

/// Same cap the app applies to the base resume field.
export const MAX_RESUME_CHARS = 12000;

export type ResumeFormat = "pdf" | "docx";

export class ResumeError extends Error {}

/// Detects the format from the file signature, not from the name.
export function detectFormat(bytes: Uint8Array): ResumeFormat | null {
  if (
    bytes[0] === 0x25 && bytes[1] === 0x50 && bytes[2] === 0x44 &&
    bytes[3] === 0x46
  ) {
    return "pdf";
  }
  if (bytes[0] === 0x50 && bytes[1] === 0x4b) return "docx";
  return null;
}

const XML_ENTITIES: Record<string, string> = {
  "&amp;": "&",
  "&lt;": "<",
  "&gt;": ">",
  "&quot;": '"',
  "&apos;": "'",
};

/// Reads the visible text of a WordprocessingML body, one line per paragraph.
export function docxXmlToText(xml: string): string {
  return xml
    .replace(/<w:tab\/>/g, "\t")
    .replace(/<w:br[^>]*\/>/g, "\n")
    .replace(/<\/w:p>/g, "\n")
    .replace(/<[^>]+>/g, "")
    .replace(/&(amp|lt|gt|quot|apos);/g, (entity) => XML_ENTITIES[entity])
    .replace(/&#(\d+);/g, (_, code) => String.fromCodePoint(Number(code)));
}

/// Collapses the whitespace PDF and Word leave behind and caps the length.
export function tidyText(text: string): string {
  return text
    .replace(/\r/g, "")
    .replace(/[ \t ]+/g, " ")
    .split("\n")
    .map((line) => line.trim())
    .join("\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim()
    .slice(0, MAX_RESUME_CHARS);
}

async function pdfToText(bytes: Uint8Array): Promise<string> {
  const pdf = await getDocumentProxy(bytes);
  const { text } = await extractText(pdf, { mergePages: false });
  return (text as string[]).join("\n\n");
}

function docxToText(bytes: Uint8Array): string {
  const files = unzipSync(bytes, {
    filter: (file) => file.name === "word/document.xml",
  });
  const xml = files["word/document.xml"];
  if (!xml) throw new ResumeError("not_docx");
  return docxXmlToText(strFromU8(xml));
}

/// Extracts the resume text, or throws [ResumeError] when the file is not a
/// readable PDF or .docx.
export async function extractResumeText(bytes: Uint8Array): Promise<string> {
  const format = detectFormat(bytes);
  if (!format) throw new ResumeError("unsupported_format");
  let raw: string;
  try {
    raw = format === "pdf" ? await pdfToText(bytes) : docxToText(bytes);
  } catch (error) {
    if (error instanceof ResumeError) throw error;
    throw new ResumeError("unreadable");
  }
  const text = tidyText(raw);
  if (!text) throw new ResumeError("empty");
  return text;
}
