import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { strToU8, zipSync } from "npm:fflate@0.8.3";
import {
  detectFormat,
  docxXmlToText,
  extractResumeText,
  ResumeError,
  tidyText,
} from "./resume.ts";

/// Builds a one page PDF with one text line per entry, with a valid xref.
function minimalPdf(lines: string[]): Uint8Array {
  const content = "BT /F1 12 Tf 72 720 Td 14 TL " +
    lines.map((line) => `(${line}) Tj T*`).join(" ") + " ET";
  const objects = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
    `<< /Length ${content.length} >>\nstream\n${content}\nendstream`,
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
  ];
  let pdf = "%PDF-1.4\n";
  const offsets: number[] = [];
  objects.forEach((body, i) => {
    offsets.push(pdf.length);
    pdf += `${i + 1} 0 obj\n${body}\nendobj\n`;
  });
  const xref = pdf.length;
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (const offset of offsets) {
    pdf += `${String(offset).padStart(10, "0")} 00000 n \n`;
  }
  pdf += `trailer\n<< /Size ${
    objects.length + 1
  } /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF\n`;
  return strToU8(pdf);
}

function minimalDocx(paragraphs: string[]): Uint8Array {
  const body = paragraphs
    .map((text) => `<w:p><w:r><w:t>${text}</w:t></w:r></w:p>`)
    .join("");
  return zipSync({
    "[Content_Types].xml": strToU8("<Types/>"),
    "word/document.xml": strToU8(
      `<?xml version="1.0"?><w:document><w:body>${body}</w:body></w:document>`,
    ),
  });
}

Deno.test("detectFormat reads the file signature", () => {
  assertEquals(detectFormat(minimalPdf(["Hola"])), "pdf");
  assertEquals(detectFormat(minimalDocx(["Hola"])), "docx");
  assertEquals(detectFormat(strToU8("plain text")), null);
});

Deno.test("extractResumeText reads a PDF", async () => {
  const text = await extractResumeText(
    minimalPdf(["Ana Perez", "Desarrolladora Flutter"]),
  );
  assertEquals(text.includes("Ana Perez"), true);
  assertEquals(text.includes("Desarrolladora Flutter"), true);
});

Deno.test("extractResumeText reads a docx paragraph per line", async () => {
  const text = await extractResumeText(
    minimalDocx(["Ana Pérez", "Flutter &amp; Dart"]),
  );
  assertEquals(text, "Ana Pérez\nFlutter & Dart");
});

Deno.test("extractResumeText rejects other files", async () => {
  await assertRejects(
    () => extractResumeText(strToU8("plain text")),
    ResumeError,
    "unsupported_format",
  );
  await assertRejects(
    () => extractResumeText(zipSync({ "a.txt": strToU8("x") })),
    ResumeError,
    "not_docx",
  );
});

Deno.test("docxXmlToText keeps tabs and line breaks", () => {
  assertEquals(
    docxXmlToText(
      "<w:p><w:r><w:t>A</w:t><w:tab/><w:t>B</w:t><w:br/></w:r></w:p>",
    ),
    "A\tB\n\n",
  );
});

Deno.test("tidyText collapses blank space", () => {
  assertEquals(tidyText("  a   b \r\n\n\n\n c  "), "a b\n\nc");
});
