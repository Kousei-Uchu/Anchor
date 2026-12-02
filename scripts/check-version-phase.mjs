// The app and the widget extension must have the same CFBundleVersion, or Xcode stops the build ("The CFBundleVersion of an app
// extension must match that of its containing parent app"). scripts/version.sh sets both in a Run Script phase called "Set version
// from git". This checks that the phase is set up so that holds:
//   - both targets have it,
//   - on the app, it comes BEFORE "Embed Foundation Extensions" (Xcode checks the match while embedding the extension),
//   - both declare the built Info.plist as an input, so they run after it has been made.
import { readFileSync } from "node:fs";

const project = readFileSync(new URL("../iOS/Anchor/Anchor.xcodeproj/project.pbxproj", import.meta.url), "utf8");
const problems = [];

const targets = [...project.matchAll(/\/\* ([^*]+?) \*\/ = \{\s*isa = PBXNativeTarget;[\s\S]*?buildPhases = \(([\s\S]*?)\);/g)]
  .map((m) => ({ name: m[1].trim(), phases: [...m[2].matchAll(/\/\* (.*?) \*\//g)].map((p) => p[1]) }));
const withVersion = targets.filter((t) => t.phases.includes("Set version from git"));
if (withVersion.length !== 2) problems.push(`Expected the "Set version from git" phase on 2 targets (the app and its widget), found ${withVersion.length}.`);
for (const t of withVersion) {
  const version = t.phases.indexOf("Set version from git");
  const embed = t.phases.indexOf("Embed Foundation Extensions");
  if (embed >= 0 && version > embed) problems.push(`${t.name}: "Set version from git" comes after "Embed Foundation Extensions", so Xcode compares the widget's new build number with the app's old one.`);
}
for (const m of project.matchAll(/\/\* Set version from git \*\/ = \{([\s\S]*?)\n\t\t\};/g)) {
  const inputs = (m[1].match(/inputPaths = \(([\s\S]*?)\);/) || [])[1] || "";
  if (!inputs.includes("INFOPLIST_PATH")) problems.push('A "Set version from git" phase does not declare the built Info.plist as an input, so it may run before the Info.plist exists.');
}

if (problems.length) {
  console.error(`FAIL: ${problems.length} problem(s) with the version build phase`);
  for (const p of problems) console.error("  - " + p);
  process.exit(1);
}
console.log("The version build phase check passed. Both targets have it, the app's runs before the extension is embedded, and both wait for the Info.plist.");
