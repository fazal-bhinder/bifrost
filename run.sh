# maximhq/bifrost, --go core/go.mod --shards 4: failing tests of the root and mcp packages, 0/1 = untouched base, 2/3 = with the fix
[ "$SHARD" -lt 2 ] && git checkout -q HEAD~1
cd core
if [ $((SHARD % 2)) = 0 ]; then P=.; else P=$(go list ./... | grep -i mcp); fi
go test $P -count=1 > /tmp/t.log 2>&1 || true
echo "HEAD $(git log -1 --format=%h) shard $SHARD"
grep -E "^(ok|FAIL)	" /tmp/t.log | awk '{print "PKG",$1,$2}'
echo "NFAIL $(grep -cE -- '--- FAIL' /tmp/t.log)"; echo "HASH $(grep -oE -- '--- FAIL: [^ ]+' /tmp/t.log | sort | sha1sum)"
grep -oE -- '^--- FAIL: [^ ]+' /tmp/t.log | sort | head -150 | tr '\n' ';' | sed 's/--- FAIL: //g'; echo
grep -iE "no such file|not found|executable|go build" /tmp/t.log | sort | uniq -c | sort -rn | head -5
