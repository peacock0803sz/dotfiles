/**
 * Claude Code の SessionStart hook 相当。spec-kit の specs/ と superpowers の
 * docs/superpowers/ の実体を notizen 側に置き、リポジトリからは symlink で参照する。
 * エージェントが最初の文書を書く前にリンクが必要なので、セッション開始時に張る。
 * resume や fork で別のディレクトリへ移ることがあるため、reason では絞らない。
 */
import { execFile } from "node:child_process";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  pi.on("session_start", async (_event, ctx) => {
    // notizen が未導入、または link を持たない古い版でもセッションは止めない
    execFile("notizen", ["link", ctx.cwd], { timeout: 5000 }, () => {});
  });
}
