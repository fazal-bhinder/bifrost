cd core
[ $SHARD = 1 ] && { git fetch -q --depth 1 https://github.com/maximhq/bifrost.git dev; git checkout -q FETCH_HEAD -- .; echo "DEV CODE"; }
if [ $SHARD = 2 ]; then go test ./providers/utils/ ./providers/bedrock/ ./providers/vertex/ -count=1 2>&1 | grep -E "^(ok|FAIL|---)|    ---"; exit; fi
rc=0; go test ./providers/bedrock/ -count=6 > /tmp/t 2>&1 || rc=$?; grep -E "^(ok|FAIL|--- FAIL)" /tmp/t | sort | uniq -c; echo rc=$rc
