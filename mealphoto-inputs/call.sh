#!/bin/sh
# usage: call.sh <jpg> <out.json>; same request shape as MealPhotoClient.estimate (POST image/jpeg, X-MACROS-Install-ID)
ID=$(uuidgen | tr A-Z a-z)
curl -sS -m 40 -X POST 'https://cal-macro-tracker-usda-proxy.jhonra121.workers.dev/v1/meal-photo/estimate' \
  -H 'Content-Type: image/jpeg' -H "X-MACROS-Install-ID: $ID" -H 'Accept: application/json' \
  -H 'User-Agent: cal-macro-tracker/1.0 (juan-test.cal-macro-tracker)' --data-binary @"$1" -o "$2" -w '%{http_code}\n'
