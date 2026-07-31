#!/usr/bin/env node

import { readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";

const [version, sha256] = process.argv.slice(2);

if (!/^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/.test(version ?? "")) {
  throw new Error("Expected an npm semantic version as the first argument.");
}

if (!/^[a-f0-9]{64}$/.test(sha256 ?? "")) {
  throw new Error("Expected a lowercase SHA-256 digest as the second argument.");
}

const formulaPath = resolve("Formula/nine-router.rb");
const original = await readFile(formulaPath, "utf8");
const url = `https://registry.npmjs.org/9router/-/9router-${version}.tgz`;
const updatedUrl = original.replace(
  /^  url "https:\/\/registry\.npmjs\.org\/9router\/-\/9router-[^"]+\.tgz"$/m,
  `  url "${url}"`
);

if (updatedUrl === original) {
  throw new Error("Could not find the Formula source URL to update.");
}

const updated = updatedUrl.replace(/^  sha256 "[a-f0-9]{64}"$/m, `  sha256 "${sha256}"`);

if (updated === updatedUrl) {
  throw new Error("Could not find the Formula source SHA-256 to update.");
}

await writeFile(formulaPath, updated);
