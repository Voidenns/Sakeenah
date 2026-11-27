import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const input = process.argv[2];
if (!input) throw new Error('Usage: node scripts/import-quran.mjs /path/to/extracted/Hafs_20');
const csv = fs.readFileSync(path.join(input, 'Quran_text.csv'));
const text = new TextDecoder('utf-8', { fatal: true }).decode(csv).replace(/^\uFEFF/, '');
// The official archive has one quoted record per line, without embedded line breaks.
const lines = text.trimEnd().split(/\r?\n/);
if (lines.shift() !== '"id","sura","aya","uthmani"') throw new Error('Unexpected official CSV schema');
const verses = lines.map(line => {
  const match = /^"(\d+)","(\d+)","(\d+)","((?:[^"]|"")*)"$/.exec(line);
  if (!match) throw new Error('Invalid CSV record');
  return { id: +match[1], surah: +match[2], number: +match[3], text: match[4].replace(/""/g, '"') };
});
const names = 'الفاتحة|البقرة|آل عمران|النساء|المائدة|الأنعام|الأعراف|الأنفال|التوبة|يونس|هود|يوسف|الرعد|إبراهيم|الحجر|النحل|الإسراء|الكهف|مريم|طه|الأنبياء|الحج|المؤمنون|النور|الفرقان|الشعراء|النمل|القصص|العنكبوت|الروم|لقمان|السجدة|الأحزاب|سبأ|فاطر|يس|الصافات|ص|الزمر|غافر|فصلت|الشورى|الزخرف|الدخان|الجاثية|الأحقاف|محمد|الفتح|الحجرات|ق|الذاريات|الطور|النجم|القمر|الرحمن|الواقعة|الحديد|المجادلة|الحشر|الممتحنة|الصف|الجمعة|المنافقون|التغابن|الطلاق|التحريم|الملك|القلم|الحاقة|المعارج|نوح|الجن|المزمل|المدثر|القيامة|الإنسان|المرسلات|النبأ|النازعات|عبس|التكوير|الانفطار|المطففين|الانشقاق|البروج|الطارق|الأعلى|الغاشية|الفجر|البلد|الشمس|الليل|الضحى|الشرح|التين|العلق|القدر|البينة|الزلزلة|العاديات|القارعة|التكاثر|العصر|الهمزة|الفيل|قريش|الماعون|الكوثر|الكافرون|النصر|المسد|الإخلاص|الفلق|الناس'.split('|');
const expectedCounts = [7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6];
if (verses.length !== 6236 || names.length !== 114) throw new Error('Incomplete Quran');
for (let i = 0; i < verses.length; i++) {
  if (verses[i].id !== i + 1 || !verses[i].text || verses[i].text.includes('\uFFFD')) throw new Error('Invalid ayah');
}
const surahs = names.map((name, i) => {
  const list = verses.filter(v => v.surah === i + 1);
  if (list.length !== expectedCounts[i] || list.some((v, n) => v.number !== n + 1)) throw new Error(`Bad surah ${i + 1}`);
  return { id: i + 1, name, count: list.length };
});
const resources = path.join(root, 'Core/Sources/SakeenahCore/Resources');
fs.mkdirSync(resources, { recursive: true });
fs.mkdirSync(path.join(root, 'App/Resources'), { recursive: true });
const quranJSON = JSON.stringify(verses);
fs.writeFileSync(path.join(resources, 'quran.json'), quranJSON);
fs.writeFileSync(path.join(resources, 'surahs.json'), JSON.stringify(surahs));
fs.copyFileSync(path.join(input, 'Hafs_20.ttf'), path.join(root, 'App/Resources/Hafs_20.ttf'));
const hash = b => crypto.createHash('sha256').update(b).digest('hex');
const manifest = {
  source: 'https://quranenc.com/downloads/assets/Hafs_20.zip',
  documentation: 'https://quranenc.com/en/home/api/',
  retrieved: '2026-11-27', edition: 'KFGQPC Uthmanic Hafs v20 via QuranEnc',
  verses: 6236, surahs: 114, csvSHA256: hash(csv),
  quranJSONSHA256: hash(Buffer.from(quranJSON)),
  fontSHA256: hash(fs.readFileSync(path.join(input, 'Hafs_20.ttf'))),
  transformations: 'Only CSV decoding and numeric metadata conversion; Quran text remains byte-for-byte identical as UTF-8 strings. No normalization of display text.'
};
fs.writeFileSync(path.join(root, 'docs/quran-provenance.json'), JSON.stringify(manifest, null, 2) + '\n');
console.log(JSON.stringify({ surahs: surahs.length, verses: verses.length, quranJSONSHA256: manifest.quranJSONSHA256 }));
