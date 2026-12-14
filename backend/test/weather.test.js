const { test } = require('node:test');
const assert = require('node:assert/strict');
const { forecast } = require('../src/services/weather');
function fixture() {
  const dates = Array.from({length: 7}, (_, i) => `2026-10-${String(8+i).padStart(2,'0')}`);
  const hourlyTimes = dates.flatMap(d => Array.from({length: 24}, (_, h) => `${d}T${String(h).padStart(2,'0')}:00`));
  return {
    timezone: 'Asia/Dhaka', utc_offset_seconds: 21600,
    current: {time:'2026-10-08T10:15', temperature_2m:31, relative_humidity_2m:80, precipitation:0.2, weather_code:61, wind_speed_10m:7, is_day:1},
    current_units: {temperature_2m:'°C',relative_humidity_2m:'%',precipitation:'mm',wind_speed_10m:'km/h'},
    daily: {time:dates, ...Object.fromEntries(['temperature_2m_max','temperature_2m_min','precipitation_sum','precipitation_probability_max','weather_code'].map(k=>[k,Array(7).fill(10)]))},
    daily_units: {temperature_2m_max:'°C',temperature_2m_min:'°C',precipitation_sum:'mm',precipitation_probability_max:'%'},
    hourly: {time:hourlyTimes,...Object.fromEntries(['temperature_2m','precipitation','precipitation_probability','wind_speed_10m','weather_code'].map(k=>[k,Array(168).fill(k==='temperature_2m'?31:1)]))},
    hourly_units: {temperature_2m:'°C',precipitation:'mm',precipitation_probability:'%',wind_speed_10m:'km/h'},
  };
}
function upstream(weather) {
  return async url => {
    if (url.hostname.startsWith('geocoding')) {
      assert.equal(url.searchParams.get('countryCode'), 'BD');
      return {ok:true,json:async()=>({results:[{country_code:'BD',name:'Dhaka',latitude:23.8,longitude:90.4}]})};
    }
    assert.equal(url.searchParams.get('timezone'), 'Asia/Dhaka');
    assert.equal(url.searchParams.get('wind_speed_unit'), 'kmh');
    assert.ok(url.searchParams.get('hourly').includes('precipitation_probability'));
    return {ok:true,json:async()=>weather};
  };
}
test('weather returns actual hourly values, units and Dhaka wall-clock timestamps', async () => {
  const data = fixture(); data.hourly.temperature_2m[10]=33.4;
  const result = await forecast('Dhaka',upstream(data));
  assert.equal(result.current.temperature_2m,31);
  assert.equal(result.hourly.temperature_2m[10],33.4);
  assert.equal(result.hourly.time[10],'2026-10-08T10:00');
  assert.equal(result.hourly.time.length,168);
});
test('incomplete arrays, wrong units and shifted timelines reject without invented data', async () => {
  for (const change of [d=>d.hourly.precipitation.pop(), d=>d.hourly_units.wind_speed_10m='mp/h', d=>d.hourly.time[5]='2026-10-08T07:00', d=>d.utc_offset_seconds=0]) {
    const data=fixture();change(data);
    await assert.rejects(forecast('Dhaka',upstream(data)),{status:502});
  }
});
test('missing readings are retained as unavailable, not replaced with zero', async () => {
  const data=fixture();data.hourly.temperature_2m[10]=null;
  assert.equal((await forecast('Dhaka',upstream(data))).hourly.temperature_2m[10],null);
});
test('weather failures and unknown districts produce explicit errors', async () => {
  await assert.rejects(forecast('Nowhere',async()=>({ok:true,json:async()=>({results:[]})})),{status:404});
  await assert.rejects(forecast('Dhaka',async()=>{throw Error('offline')}),{status:502});
});

test('dropdown catalogue contains all 64 districts, eight divisions and reviewed town coordinates', async () => {
  const fs = require('node:fs');
  const path = require('node:path');
  const source = require('../src/data/weather_locations.json');
  const mobile = JSON.parse(fs.readFileSync(path.join(__dirname,'../../mobile/assets/data/weather_locations.json')));
  assert.deepEqual(source, mobile);
  const places = source.locations;
  assert.equal(places.filter(p => p.kind === 'district').length, 64);
  assert.equal(new Set(places.map(p => p.division)).size, 8);
  assert.equal(new Set(places.map(p => p.name)).size, places.length);
  for (const place of places) {
    assert.ok(place.latitude >= 20 && place.latitude <= 27 && place.longitude >= 88 && place.longitude <= 93);
    let requests = 0;
    const result = await forecast(place.name, async url => {
      requests++;
      assert.equal(url.hostname, 'api.open-meteo.com');
      assert.equal(Number(url.searchParams.get('latitude')), place.latitude);
      assert.equal(Number(url.searchParams.get('longitude')), place.longitude);
      return {ok:true,json:async()=>fixture()};
    });
    assert.equal(requests, 1);
    assert.equal(result.location.name, place.name);
    assert.equal(result.location.division, place.division);
  }
});

test('custom town searches exclude other countries and non-town results', async () => {
  const result = await forecast('Custom town', async url => {
    if (url.hostname.startsWith('geocoding')) return {ok:true,json:async()=>({results:[
      {country_code:'US',feature_code:'PPL',name:'Wrong country'},
      {country_code:'BD',feature_code:'AIRP',name:'Airport'},
      {country_code:'BD',feature_code:'PPL',name:'Custom town',latitude:24,longitude:90},
    ]})};
    return {ok:true,json:async()=>fixture()};
  });
  assert.equal(result.location.name,'Custom town');
});
