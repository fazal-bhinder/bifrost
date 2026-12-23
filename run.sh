# --node 22 : structural check of provider-harness.json for the feature words in the last commit
mkdir -p tmp; S=tests/e2e/api/collections/provider-harness.json
node tests/e2e/api/runners/augment-provider-harness.mjs --source $S --out tmp/a.json | tail -5
for k in "bedrock batch counts" "unfetchable url source"; do node tests/e2e/api/runners/filter-collection.mjs --source tmp/a.json --out tmp/f.json --feature "$k" --include-preview 2>&1 | tail -4 || true
node -e 'const w=(i)=>i.flatMap(x=>x.item?w(x.item):[x.name]);console.log(process.argv[1],w(require("./tmp/f.json").item))' "$k"; done
for t in tests/e2e/api/collections/collection-scripts.test.mjs $(ls tests/e2e/api/runners/lib/*harness*.test.mjs tests/e2e/api/runners/*.test.mjs 2>/dev/null); do echo "== $t"; timeout 100 node $t 2>&1 | tail -4 || true; done
