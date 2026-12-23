# --go core/go.mod --node 22 --shards 2 : 0 base, 1 fix, real gateway with dummy keys
node -v; npm i -g newman@6 >/dev/null 2>&1; make setup-workspace >/dev/null 2>&1 || true; ls go.work
     mkdir -p transports/bifrost-http/ui && echo x > transports/bifrost-http/ui/index.html
     [ $SHARD = 0 ] || ( cd transports && go build -o /tmp/gw-fix ./bifrost-http ) && echo "BUILD"
     N=fix; [ $SHARD = 1 ] || { N=base; git checkout -q HEAD~1 -- core; ( cd transports && go build -o /tmp/gw-base ./bifrost-http ) && echo "BUILD BASE"; }
     openssl genrsa 2048 2>/dev/null > /tmp/k.pem
     python3 - <<'P'
import json
c=json.load(open("tests/e2e/api/collections/provider-harness.json")); c["item"]=[i for i in c["item"] if i["name"].startswith("600. An image")]; json.dump(c,open("/tmp/c.json","w"))
sa={"type":"service_account","project_id":"p","private_key_id":"k","private_key":open("/tmp/k.pem").read(),"client_email":"x@p.iam.gserviceaccount.com","client_id":"1","token_uri":"http://127.0.0.1:9/token"}
cfg={"client":{"enforce_auth_on_inference":False},"providers":{"bedrock":{"keys":[{"name":"b","value":"","weight":1,"models":["*"],"bedrock_key_config":{"access_key":"AKIAEXAMPLE","secret_key":"dummy","region":"us-east-1"}}]},
 "vertex":{"keys":[{"name":"v","value":"","weight":1,"models":["*"],"vertex_key_config":{"project_id":"p","region":"us-east5","auth_credentials":json.dumps(sa)}}]}}}
import os
for n in("base","fix"): os.makedirs("/tmp/"+n,exist_ok=True); json.dump(cfg,open("/tmp/%s/config.json"%n,"w"))
P
     port=8091
     for n in $N; do echo "===== $n"; /tmp/gw-$n -app-dir /tmp/$n -port $port > /tmp/$n.log 2>&1 & 
       for i in $(seq 60); do curl -sf localhost:$port/health >/dev/null && break; sleep 1; done
       for m in "bedrock/global.anthropic.claude-haiku-4-5-20251001-v1:0" vertex/claude-sonnet-4-6; do for u in http://10.0.0.1/x.png https://example.com/does-not-exist.png https://no-such-host-7731.invalid/x.png; do
         curl -s -m 40 -w ' -> %{http_code}\n' localhost:$port/anthropic/v1/messages -H 'content-type: application/json' -d "{\"model\":\"$m\",\"max_tokens\":32,\"messages\":[{\"role\":\"user\",\"content\":[{\"type\":\"image\",\"source\":{\"type\":\"url\",\"url\":\"$u\"}},{\"type\":\"text\",\"text\":\"Describe.\"}]}]}"; done; done
       newman run /tmp/c.json --env-var baseUrl=http://localhost:$port --reporters cli 2>&1 | grep -E "✓|[0-9]+\. |→|assertions|\[4|\[5" | head -40 || true
       tail -3 /tmp/$n.log | cut -c1-300; port=$((port+1)); done; echo "GATEWAY DONE" 