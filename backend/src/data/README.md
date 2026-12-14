# Bangladesh weather dropdown catalogue

`weather_locations.json` is the canonical file; copy it unchanged to `mobile/assets/data/weather_locations.json` after any reviewed update. A backend test compares the copies. Flutter bundles it so menus remain available offline; the API uses the same preset names and coordinates without a fuzzy lookup on each request.

Coverage: all 8 divisions and 64 district headquarters, plus Savar, Tongi, Bhairab, Akhaura, Ishwardi, Mongla, Benapole, Kuakata, Sreemangal and Saidpur. Selecting a division defaults to its capital; a district selection represents its town/headquarters, not an area-wide average. Other towns remain searchable through the Bangladesh-only geocoder.

Sources checked 2026-10-08:

- Administrative membership/names: [Bangladesh National Portal](https://bangladesh.gov.bd/views/district-list/District-List/).
- Coordinates and GeoNames IDs: [Open-Meteo geocoding](https://open-meteo.com/en/docs/geocoding-api), with `countryCode=BD`; attribution remains visible in the weather UI. Its location data comes from GeoNames.

Review found that first-result fuzzy matching selected the wrong Gopalganj, Rajbari, Chuadanga, Meherpur and Kurigram. Catalogue records were chosen using the corresponding district. Common English spelling differences (Chattogram/Chittagong, Cumilla/Comilla, Jashore/Jessore, Bogura/Bogra) are handled by the canonical label and pinned coordinates. Noakhali uses Maijdi, its headquarters. Cox's Bazar uses the populated-place record rather than its airport.

GeoNames record 8432944 for Jhalakati has coordinates 22.64265, 90.20109 but stale/missing administrative fields in the geocoder response. Its dropdown division is Barishal, following the government list. Source ID/name/coordinates are retained; the incorrect Dhaka label is not shown. District metadata is not used as an estimate of area-wide weather.

The initial 74 geocoding responses were retrieved and reviewed. Automated tests cover every catalogue entry's forecast coordinate mapping and mobile/backend equality. Live weather is spot-checked separately; a mocked forecast test is not evidence of 74 live forecast requests.

Final delivery adjustment: run `node scripts/sync-weather-locations.cjs` from the repository root after updating the canonical JSON. It updates the bundled JSON copy and generates the synchronous Dart menu in `mobile/lib/features/weather/models/weather_locations.dart`. This removes runtime asset-loading delay from the dropdown. The menu does not need a network or asynchronous file read. The final APK includes this generated menu; the full Flutter suite was not rerun after the user asked to prioritize delivery.
