cd core; T="./providers/utils ./providers/bedrock ./providers/vertex ./providers/openai ./providers/anthropic"
N=TestFetchAndEncodeURL_FailureIsACallerError
case "$SHARD" in
0) echo "gofmt: [$(gofmt -l providers/utils)]"; go vet ./providers/utils && echo VET OK; go test ./providers/utils -race -count=5 -v -run "$N" | grep -E "^ *--- |^ok|^FAIL|RACE" ; rc=0; go test $T -count=1 > /tmp/t.log 2>&1 || rc=$?; grep -E "^(ok|FAIL|--- FAIL|panic)|    --- FAIL" /tmp/t.log; echo rc=$rc; exit $rc ;;
1) git show HEAD~1:core/providers/utils/fetch.go > providers/utils/fetch.go; go test ./providers/utils -count=1 -v -run "$N" | grep -E "^ *--- |reported as" || true ;;
esac
