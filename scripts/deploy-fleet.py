#!/usr/bin/env python3
"""Deploy dao-automerge v3 workflow + rotate DAO_MERGE_TOKEN across dao-genesis org."""
import base64, json, os, sys, time, urllib.request
from nacl import encoding, public

T = os.environ["OT"]          # pushing/admin token (oumanushinilla)
MT = os.environ["MT"]         # new DAO_MERGE_TOKEN value
ORG = "dao-genesis"
REPOS = """AGI AI-Travel-Film ARGs-Paper Dao-3D-Modeling-Agent Dao-PCB-Design-Agent Dao-Windows-Agent
DevCatalyst Hello-World MIGPT-EASY ScreenStream SecondHandBooks agent-remote-repair ai_virtual_mate_web
arcgis-agent campus-delivery clash-agent core dao-automation dao-bridge-hub dao-factory-omega devin-remote
ghost_shell kiro-assistant mcp-test-repo multi-directional-chinese-characters remote vr-xianxia-jianzhen
windows-desktop-automation windsurf-assistant xuexi-fuxi zhouyoukang ha-copilot""".split()

WF = open(".github/workflows/dao-automerge.yml", "rb").read()
CFG = open(".dao/automation.yml", "rb").read()

def api(method, path, data=None, raw=False):
    req = urllib.request.Request("https://api.github.com" + path, method=method,
        data=json.dumps(data).encode() if data is not None else None,
        headers={"Authorization": "Bearer " + T, "Accept": "application/vnd.github+json"})
    try:
        with urllib.request.urlopen(req) as r:
            b = r.read()
            return r.status, (b if raw else (json.loads(b) if b else {}))
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")

def put_secret(repo):
    st, k = api("GET", f"/repos/{ORG}/{repo}/actions/secrets/public-key")
    if st != 200: return f"pubkey {st}"
    sealed = public.SealedBox(public.PublicKey(k["key"].encode(), encoding.Base64Encoder())).encrypt(MT.encode())
    st, _ = api("PUT", f"/repos/{ORG}/{repo}/actions/secrets/DAO_MERGE_TOKEN",
                {"encrypted_value": base64.b64encode(sealed).decode(), "key_id": k["key_id"]})
    return f"secret {st}"

def put_file(repo, path, content, msg):
    st, cur = api("GET", f"/repos/{ORG}/{repo}/contents/{path}")
    body = {"message": msg, "content": base64.b64encode(content).decode()}
    if st == 200:
        if base64.b64decode(cur.get("content", "")) == content: return "same"
        body["sha"] = cur["sha"]
    st, r = api("PUT", f"/repos/{ORG}/{repo}/contents/{path}", body)
    return f"{st}"

for repo in REPOS:
    if repo == "dao-automation":
        print(repo, put_secret(repo), "wf central", flush=True); time.sleep(2); continue
    res = [put_secret(repo)]
    res.append("wf " + put_file(repo, ".github/workflows/dao-automerge.yml", WF,
        "chore: 道自动化 automerge v3 (ignore_checks/旧PR优先/15分钟兜底)"))
    st, _ = api("GET", f"/repos/{ORG}/{repo}/contents/.dao/automation.yml")
    if st == 404:
        res.append("cfg " + put_file(repo, ".dao/automation.yml", CFG, "chore: 安装道自动化中央配置"))
    print(repo, *res, flush=True)
    time.sleep(4)
print("DONE")
