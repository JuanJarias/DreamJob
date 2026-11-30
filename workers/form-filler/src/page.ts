// Runs inside the browser page, so it must stay self-contained: Playwright
// serializes the function and no imports are available there.
export function collectFields() {
  const visible = (el: Element) => {
    const style = window.getComputedStyle(el as HTMLElement);
    const box = (el as HTMLElement).getBoundingClientRect();
    return style.display !== 'none' && style.visibility !== 'hidden' && box.width > 0 && box.height > 0;
  };
  const labelOf = (el: HTMLElement): string => {
    const id = el.getAttribute('id');
    if (id) {
      const byFor = document.querySelector(`label[for="${CSS.escape(id)}"]`);
      if (byFor?.textContent?.trim()) return byFor.textContent;
    }
    const wrapping = el.closest('label');
    if (wrapping?.textContent?.trim()) return wrapping.textContent;
    const labelledBy = el.getAttribute('aria-labelledby');
    if (labelledBy) {
      const text = labelledBy
        .split(/\s+/)
        .map((ref) => document.getElementById(ref)?.textContent ?? '')
        .join(' ')
        .trim();
      if (text) return text;
    }
    return el.getAttribute('aria-label') ?? el.getAttribute('placeholder') ?? el.getAttribute('name') ?? '';
  };

  const skipped = new Set(['hidden', 'submit', 'button', 'reset', 'password', 'file', 'image', 'checkbox']);
  const controls = Array.from(document.querySelectorAll('input, textarea, select')) as HTMLElement[];
  const fields: { label: string; type: string; required: boolean; options: string[]; key: string }[] = [];
  const radioGroups = new Map<string, number>();

  for (const el of controls) {
    const tag = el.tagName.toLowerCase();
    const type = (el.getAttribute('type') ?? 'text').toLowerCase();
    if (tag === 'input' && skipped.has(type)) continue;
    if ((el as unknown as HTMLInputElement).disabled || (el as unknown as HTMLInputElement).readOnly) continue;

    if (tag === 'input' && type === 'radio') {
      const name = el.getAttribute('name') ?? '';
      if (!visible(el) || !name) continue;
      const option = labelOf(el).trim();
      const existing = radioGroups.get(name);
      if (existing !== undefined) {
        fields[existing].options.push(option);
        continue;
      }
      const fieldset = el.closest('fieldset');
      const legend = fieldset?.querySelector('legend')?.textContent ?? name;
      radioGroups.set(name, fields.length);
      fields.push({ label: legend, type: 'radio', required: (el as unknown as HTMLInputElement).required, options: [option], key: `radio:${name}` });
      continue;
    }
    if (!visible(el)) continue;
    if (tag === 'select') {
      const options = Array.from((el as unknown as HTMLSelectElement).options)
        .filter((o) => o.value !== '')
        .map((o) => o.textContent?.trim() ?? '');
      fields.push({ label: labelOf(el), type: 'select', required: (el as unknown as HTMLSelectElement).required, options, key: `control:${controls.indexOf(el)}` });
      continue;
    }
    fields.push({
      label: labelOf(el),
      type: tag === 'textarea' ? 'textarea' : 'text',
      required: (el as unknown as HTMLInputElement).required,
      options: [],
      key: `control:${controls.indexOf(el)}`,
    });
  }
  return fields;
}
