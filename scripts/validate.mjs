import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const file = p => fs.readFileSync(path.join(root, p));
const hash = bytes => crypto.createHash('sha256').update(bytes).digest('hex');
const provenance = JSON.parse(file('docs/quran-provenance.json'));
const quranData = file('Core/Sources/SakeenahCore/Resources/quran.json');
const verses = JSON.parse(quranData);
const surahs = JSON.parse(file('Core/Sources/SakeenahCore/Resources/surahs.json'));
assert.equal(hash(quranData), provenance.quranJSONSHA256, 'Quran integrity mismatch');
assert.equal(hash(file('App/Resources/Hafs_20.ttf')), provenance.fontSHA256, 'Font mismatch');
assert.equal(verses.length, 6236);
assert.equal(surahs.length, 114);
assert.equal(surahs.reduce((n, s) => n + s.count, 0), 6236);
const allIDs = new Set();
for (const surah of surahs) {
  const items = verses.filter(v => v.surah === surah.id);
  assert.equal(items.length, surah.count);
  for (const [i, ayah] of items.entries()) {
    assert.equal(ayah.number, i + 1);
    assert.ok(ayah.text.length > 0 && !ayah.text.includes('\uFFFD'));
    assert.ok(!allIDs.has(ayah.id));
    allIDs.add(ayah.id);
  }
}
assert.equal(Math.max(...allIDs), 6236);
assert.equal(Math.min(...allIDs), 1);
for (const name of ['App', 'Widget']) {
  const entitlement = file(`Configuration/${name}.entitlements`).toString();
  assert.ok(entitlement.includes('$(APP_GROUP_ID)'));
  assert.ok(file(`Configuration/${name === 'App' ? 'App' : 'Widget'}-Info.plist`).toString().includes('$(APP_GROUP_ID)'));
}
const files = fs.readdirSync(path.join(root, 'App')).filter(n => n.endsWith('.swift'));
assert.ok(files.length >= 8);
console.log('PASS: 114 surahs, 6,236 sequential ayahs, unique IDs, immutable text/font SHA-256, shared App Group configuration.');
