SHARD=$((SHARD+5))
# maximhq/bifrost #9530, --go core/go.mod --node 22 --shards 7: 0 touched packages, 1 new test without the fix, 2-4 rest of core, 5/6 real gateway base/fix
T="./providers/utils ./providers/bedrock ./providers/cohere ./providers/anthropic ./providers/gemini ./providers/databricks"
old() { git show HEAD~2:core/providers/utils/utils.go > core/providers/utils/utils.go; for f in responses utils; do git show HEAD~2:core/providers/bedrock/$f.go > core/providers/bedrock/$f.go; done; }
N=TestReasoningBudgetTooLowIsABadRequest
case "$SHARD" in
0) cd core; echo "gofmt: [$(gofmt -l $(git diff --name-only --relative HEAD~2 -- '*.go') | tr '\n' ' ')]"; go vet $T && echo VET OK
   go test ./providers/bedrock -count=1 -v -run "$N" | grep -E "^ *--- |^ok"; rc=0; go test $T -count=1 > /tmp/t.log 2>&1 || rc=$?; grep -E "^(ok|FAIL|--- FAIL|panic)|    --- FAIL" /tmp/t.log | head -40; echo rc=$rc; exit $rc ;;
1) old; cd core; go test ./providers/bedrock -count=1 -v -run "$N" | grep -E "^ *--- |got " || true ;;
2|3|4) cd core; go build ./... && echo BUILD OK
   rc=0; go test $(go list ./... | grep -Ev 'providers/(utils|bedrock|cohere|anthropic|gemini|databricks)$' | awk -v s=$((SHARD-2)) 'NR%3==s') -count=1 > /tmp/t.log 2>&1 || rc=$?
   grep -c "^ok " /tmp/t.log || true; grep -E "^(FAIL|--- FAIL|panic)" /tmp/t.log | head -60 || true; echo "REST rc=$rc" ;;
5|6) npm i -g newman@6 >/dev/null 2>&1; make setup-workspace >/dev/null 2>&1 || true; ls go.work
   mkdir -p transports/bifrost-http/ui && echo x > transports/bifrost-http/ui/index.html
   [ $SHARD = 6 ] || old; ( cd transports && go build -o /tmp/gw ./bifrost-http ) && echo "BUILD $SHARD"
   python3 - <<'P'
import json,os
c=json.load(open("tests/e2e/api/collections/provider-harness.json")); c["item"]=[i for i in c["item"] if i["name"].startswith("601. Thinking")]; json.dump(c,open("/tmp/c.json","w"))
k=lambda **x:{"keys":[dict(name="k",value="dummy",weight=1,models=["*"],**x)]}
os.makedirs("/tmp/a",exist_ok=True); json.dump({"client":{"enforce_auth_on_inference":False},"providers":{"bedrock":k(bedrock_key_config={"access_key":"AKIAEXAMPLE","secret_key":"dummy","region":"us-east-1"}),"cohere":k()}},open("/tmp/a/config.json","w"))
P
   /tmp/gw -app-dir /tmp/a -port 8091 > /tmp/gw.log 2>&1 &
   for i in $(seq 60); do curl -sf localhost:8091/health >/dev/null && break; sleep 1; done
   M=bedrock/global.anthropic.claude-haiku-4-5-20251001-v1:0; P='"messages":[{"role":"user","content":"Hi"}]'
   r() { echo "## $1"; curl -s -m 30 -w ' -> %{http_code}\n' localhost:8091$2 -H 'content-type: application/json' -d "$3" | cut -c1-420; }
   r adaptive /anthropic/v1/messages "{\"model\":\"$M\",\"max_tokens\":64,\"thinking\":{\"type\":\"adaptive\"},$P}"
   r chat-effort /v1/chat/completions "{\"model\":\"$M\",\"max_completion_tokens\":64,\"reasoning\":{\"effort\":\"high\"},$P}"
   r chat-budget /v1/chat/completions "{\"model\":\"$M\",\"max_completion_tokens\":2048,\"reasoning\":{\"max_tokens\":100},$P}"
   newman run /tmp/c.json --env-var baseUrl=http://localhost:8091 --reporters cli 2>&1 | grep -E "✓|[0-9]+\. |→|assertions|\[4|\[5" | head -30 || true; echo GATEWAY DONE ;;
esac
