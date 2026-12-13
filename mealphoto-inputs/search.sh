#!/bin/sh
# usage: search.sh <query> <out.json>  (GET /v2/foods/search?q=, same as FoodSearchClient)
curl -sS -m 30 -G 'https://cal-macro-tracker-usda-proxy.jhonra121.workers.dev/v2/foods/search' --data-urlencode "q=$1" \
 -H 'Accept: application/json' -H 'User-Agent: cal-macro-tracker/1.0 (juan-test.cal-macro-tracker)' -o "$2" -w '%{http_code}'
