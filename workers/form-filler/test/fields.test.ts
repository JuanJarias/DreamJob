import assert from 'node:assert/strict';
import { test } from 'node:test';
import { cleanFields, matchOption, parseAnswers, parseFormUrl, RequestError } from '../src/fields.ts';

test('matchOption finds options by text, prefix and yes or no answers', () => {
  const years = ['Menos de 1 año', 'Entre 1 y 3 años', 'Más de 3 años'];
  assert.equal(matchOption(years, 'entre 1 y 3 años'), 'Entre 1 y 3 años');
  assert.equal(matchOption(years, 'Más de 3 años de experiencia en apps'), 'Más de 3 años');
  assert.equal(matchOption(['Sí', 'No'], 'Sí, puedo empezar el lunes'), 'Sí');
  assert.equal(matchOption(['Sí', 'No'], 'Claro que sí'), 'Sí');
  assert.equal(matchOption(['Sí', 'No'], 'no por ahora'), 'No');
  assert.equal(matchOption(years, 'Depende del proyecto'), null);
});

test('cleanFields drops unlabeled controls, trims labels and caps the list', () => {
  const raw = Array.from({ length: 20 }, (_, index) => ({
    index,
    label: index === 0 ? '   ' : `  Pregunta   ${index} *`,
    type: 'text' as const,
    required: false,
    options: [],
  }));
  const fields = cleanFields(raw);
  assert.equal(fields.length, 15);
  assert.equal(fields[0].label, 'Pregunta 1');
  assert.equal(fields[0].index, 1);
});

test('parseFormUrl accepts public pages and rejects local or invalid ones', () => {
  assert.equal(parseFormUrl('https://empleos.example.com/form').hostname, 'empleos.example.com');
  for (const bad of ['ftp://x.com', 'http://localhost:8080', 'http://192.168.0.4', 'no es url', 42]) {
    assert.throws(() => parseFormUrl(bad), RequestError);
  }
});

test('parseAnswers validates shape and size', () => {
  assert.deepEqual(parseAnswers([{ index: 2, value: 'Cali' }]), [{ index: 2, value: 'Cali' }]);
  assert.throws(() => parseAnswers([]), RequestError);
  assert.throws(() => parseAnswers([{ index: -1, value: 'x' }]), RequestError);
  assert.throws(() => parseAnswers([{ index: 1, value: 3 }]), RequestError);
});
