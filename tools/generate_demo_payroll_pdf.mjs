// Generates a small, text-based payroll PDF for testing the in-app payroll
// import flow. The app matches employee names / employee IDs that already
// exist in the app, so the employees below must be created in the app first
// (or pass your own list as a JSON file).
//
// Usage:
//   node tools/generate_demo_payroll_pdf.mjs
//   node tools/generate_demo_payroll_pdf.mjs samples/my-payroll.pdf
//   node tools/generate_demo_payroll_pdf.mjs samples/my-payroll.pdf my-employees.json
//
// Employee JSON shape:
//   [{ "id": "EMP-001", "name": "Aziz Karimov",
//      "base": 4500000, "allowances": 500000, "deductions": 250000 }]

import fs from 'node:fs';
import path from 'node:path';

const defaultEmployees = [
  { id: 'EMP-001', name: 'Aziz Karimov', base: 4500000, allowances: 500000, deductions: 250000 },
  { id: 'EMP-002', name: 'Dilnoza Yusupova', base: 3800000, allowances: 350000, deductions: 200000 },
  { id: 'EMP-003', name: 'Sardor Tursunov', base: 5200000, allowances: 700000, deductions: 300000 },
];

const outputPath = process.argv[2] || 'samples/payroll-august-2026-demo.pdf';
const employeesPath = process.argv[3];

let employees = defaultEmployees;
if (employeesPath) {
  const parsed = JSON.parse(fs.readFileSync(employeesPath, 'utf8'));
  if (!Array.isArray(parsed) || parsed.length === 0) {
    throw new Error('Employee JSON must be a non-empty array.');
  }
  employees = parsed;
}

const money = (value) => Number(value).toLocaleString('en-US');
const period = 'AUGUST 2026';

const lines = [];
const push = (text, { size = 11, bold = false, y, x = 50 } = {}) =>
  lines.push({ text, size, bold, x, y });

push('MUALLIM GROUP', { size: 20, bold: true, y: 790 });
push('PAYROLL REPORT - ' + period, { size: 13, bold: true, y: 764 });
push('Currency: UZS', { size: 10, y: 744 });

const headerY = 712;
const columns = [
  ['Employee ID', 50],
  ['Employee Name', 140],
  ['Base Salary', 300],
  ['Allowances', 400],
  ['Net Pay', 500],
];
for (const [label, x] of columns) {
  push(label, { size: 10, bold: true, x, y: headerY });
}

let y = headerY - 26;
for (const employee of employees) {
  const base = Number(employee.base) || 0;
  const allowances = Number(employee.allowances) || 0;
  const deductions = Number(employee.deductions) || 0;
  const net = base + allowances - deductions;
  push(
    `${employee.id}   ${employee.name}   ${money(base)}   ${money(allowances)}   ${money(net)}`,
    { size: 10, y },
  );
  y -= 22;
}

push('', { y: y - 10 });
push('Test document for payroll PDF import. Not a real payroll document.', {
  size: 8,
  y: 40,
});

const escape = (text) =>
  text.replaceAll('\\', '\\\\').replaceAll('(', '\\(').replaceAll(')', '\\)');

let content = '';
for (const line of lines) {
  if (line.text === '') continue;
  const font = line.bold ? '/F2' : '/F1';
  content += `BT ${font} ${line.size} Tf ${line.x} ${line.y} Td (${escape(line.text)}) Tj ET\n`;
}

const objects = [
  '<< /Type /Catalog /Pages 2 0 R >>',
  '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
  '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] ' +
    '/Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>',
  '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
  '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>',
  `<< /Length ${Buffer.byteLength(content, 'latin1')} >>\nstream\n${content}endstream`,
];

const parts = [Buffer.from('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n', 'latin1')];
const offsets = [0];
for (let i = 0; i < objects.length; i++) {
  offsets.push(Buffer.concat(parts).length);
  parts.push(Buffer.from(`${i + 1} 0 obj\n${objects[i]}\nendobj\n`, 'latin1'));
}

const xrefOffset = Buffer.concat(parts).length;
let xref = `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
for (let i = 1; i <= objects.length; i++) {
  xref += `${String(offsets[i]).padStart(10, '0')} 00000 n \n`;
}
xref +=
  `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n` +
  `startxref\n${xrefOffset}\n%%EOF\n`;
parts.push(Buffer.from(xref, 'latin1'));

const outputDir = path.dirname(outputPath);
fs.mkdirSync(outputDir, { recursive: true });
fs.writeFileSync(outputPath, Buffer.concat(parts));

console.log(`Wrote ${outputPath}`);
for (const employee of employees) {
  console.log(`  ${employee.id}  ${employee.name}`);
}
