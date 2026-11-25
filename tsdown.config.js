import { defineConfig } from "tsdown";
import { ember } from "@nullvoxpopuli/ember-rolldown";

export default defineConfig({
  entry: ["./src/index.ts"],
  format: ["esm", "iife"],
  globalName: "BsThread",
  minify: true,
  plugins: [ember({ bundle: true })],
});
