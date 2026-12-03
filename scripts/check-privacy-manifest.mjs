// Checks that the privacy manifests match what the Swift code does.
//
// 1. Every "required reason" API category the code uses is declared in that target's PrivacyInfo.xcprivacy.
//    Apple scans for these and warns or rejects when one is missing (ITMS-91053).
// 2. The app manifest still says what the App Store answers say: no tracking, no collected data types.
//    If you ever change that, docs/APP_STORE_DECLARATIONS.md and Privacy.tsx change in the same patch.
//
// This reads the app's own code only. A package such as FluidAudio is covered by hand (see the comment
// beside DiskSpace in docs/APP_STORE_DECLARATIONS.md). Files shared by the app and the widget are
// checked against both manifests only if they sit in that target's folder.

import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const targets = [
  { name: 'Anchor', dir: 'iOS/Anchor/Anchor', manifest: 'iOS/Anchor/Anchor/PrivacyInfo.xcprivacy' },
  { name: 'AnchorWidget', dir: 'iOS/Anchor/AnchorWidget', manifest: 'iOS/Anchor/AnchorWidget/PrivacyInfo.xcprivacy' },
];

const categories = {
  NSPrivacyAccessedAPICategoryFileTimestamp:
    /contentModificationDateKey|creationDateKey|contentAccessDateKey|attributeModificationDateKey|NSFileCreationDate|NSFileModificationDate|FileAttributeKey\.(creationDate|modificationDate)|\[\s*\.(creationDate|modificationDate)\s*\]|\.contentModificationDate\b/,
  NSPrivacyAccessedAPICategoryUserDefaults: /\bUserDefaults\b|@AppStorage/,
  NSPrivacyAccessedAPICategoryDiskSpace: /volumeAvailableCapacity|volumeTotalCapacity|systemFreeSize|systemFreeNodes|\bstatfs\b|\bstatvfs\b|\bfstatfs\b/,
  NSPrivacyAccessedAPICategorySystemBootTime: /systemUptime|mach_absolute_time|mach_continuous_time|kern\.boottime/,
  NSPrivacyAccessedAPICategoryActiveKeyboards: /activeInputModes/,
};

function swiftFiles(dir) {
  const out = [];
  for (const entry of readdirSync(dir)) {
    const path = join(dir, entry);
    const info = statSync(path);
    if (info.isDirectory()) out.push(...swiftFiles(path));
    else if (entry.endsWith('.swift')) out.push(path);
  }
  return out;
}

function stripComments(text) {
  return text.replace(/\/\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, '');
}

let failed = false;
for (const target of targets) {
  const manifest = readFileSync(join(root, target.manifest), 'utf8');
  const declared = new Set([...manifest.matchAll(/<string>(NSPrivacyAccessedAPICategory\w+)<\/string>/g)].map((m) => m[1]));
  const used = new Map();
  for (const file of swiftFiles(join(root, target.dir))) {
    const text = stripComments(readFileSync(file, 'utf8'));
    for (const [category, pattern] of Object.entries(categories)) {
      if (pattern.test(text) && !used.has(category)) used.set(category, file.replace(root + '/', ''));
    }
  }
  for (const [category, file] of used) {
    if (!declared.has(category)) {
      failed = true;
      console.error(`  ${target.name}: ${category} is used in ${file} but is not declared in ${target.manifest}.`);
      console.error('  Add it with a reason from Apple\'s "Describing use of required reason API" page.');
    }
  }
  if (!/<key>NSPrivacyTracking<\/key>\s*<false\/>/.test(manifest)) {
    failed = true;
    console.error(`  ${target.name}: NSPrivacyTracking is not false.`);
  }
  if (!/<key>NSPrivacyCollectedDataTypes<\/key>\s*<array\/>/.test(manifest)) {
    failed = true;
    console.error(`  ${target.name}: the manifest lists collected data types, but the App Store answer is that none are collected. Change docs/APP_STORE_DECLARATIONS.md and Privacy.tsx with it.`);
  }
  console.log(`  ok: ${target.name} declares ${[...declared].length} categories, uses ${used.size}`);
}
if (failed) process.exit(1);
