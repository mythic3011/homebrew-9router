#!/usr/bin/env node

import { execFileSync } from "node:child_process";
import { readFile } from "node:fs/promises";
import { resolve } from "node:path";

const [tarballArgument, manifestArgument, expectedVersion] = process.argv.slice(2);

if (!tarballArgument || !manifestArgument || !expectedVersion) {
  throw new Error(
    "Usage: verify-npm-artifact.mjs <package.tgz> <package.json> <expected-version>"
  );
}

const tarball = resolve(tarballArgument);
const manifest = resolve(manifestArgument);
const packageJson = JSON.parse(await readFile(manifest, "utf8"));
const bundled = packageJson.bundleDependencies ?? packageJson.bundledDependencies ?? [];
const declared = Object.keys(packageJson.dependencies ?? {});

if (!Array.isArray(bundled)) {
  throw new Error("bundleDependencies must be an array.");
}

if (!/^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/.test(packageJson.version ?? "")) {
  throw new Error(`Invalid package version: ${packageJson.version}`);
}

if (packageJson.name !== "9router") {
  throw new Error(`Unexpected package name: ${packageJson.name}`);
}

if (packageJson.version !== expectedVersion) {
  throw new Error(
    `Unexpected package version: expected ${expectedVersion}, received ${packageJson.version}`
  );
}

const entries = new Set(
  execFileSync("tar", ["-tzf", tarball], { encoding: "utf8" }).trim().split("\n")
);
const missing = bundled.filter(
  (dependency) => !entries.has(`package/node_modules/${dependency}/package.json`)
);

if (missing.length > 0) {
  throw new Error(`npm tarball is missing bundled dependencies: ${missing.join(", ")}`);
}

const compareVersions = (left, right) => {
  for (let index = 0; index < 3; index += 1) {
    if (left[index] !== right[index]) return left[index] - right[index];
  }
  return 0;
};

const versionParts = packageJson.version.split("-", 1)[0].split(".").map(Number);
const isLegacy = compareVersions(versionParts, [0, 5, 45]) <= 0;

if (!isLegacy) {
  const unbundled = declared.filter((dependency) => !bundled.includes(dependency));
  if (bundled.length === 0 || unbundled.length > 0) {
    throw new Error(
      `npm tarball has unbundled runtime dependencies: ${unbundled.join(", ") || "all"}`
    );
  }
}

console.log(`Verified npm artifact ${packageJson.name}@${packageJson.version}.`);
