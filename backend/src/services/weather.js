const { HttpError, text } = require('../utils/validation');
const cache = new Map();
const { locations } = require('../data/weather_locations.json');
const dailyFields = ['temperature_2m_max', 'temperature_2m_min', 'precipitation_sum', 'precipitation_probability_max', 'weather_code'];
const hourlyFields = ['temperature_2m', 'precipitation', 'precipitation_probability', 'wind_speed_10m', 'weather_code'];
const currentFields = ['temperature_2m', 'relative_humidity_2m', 'precipitation', 'weather_code', 'wind_speed_10m', 'is_day'];
const localTimestamp = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/;
const validNumber = value => value === null || (typeof value === 'number' && Number.isFinite(value));

// Local ISO timestamps are intentionally preserved. Clients must not reinterpret
// Asia/Dhaka wall-clock values in the phone's own timezone.
function validateWeather(weather) {
  const fail = () => { throw new HttpError(502, 'Weather service returned incomplete data'); };
  if (weather.timezone !== 'Asia/Dhaka' || weather.utc_offset_seconds !== 21600 ||
      !localTimestamp.test(weather.current?.time) ||
      currentFields.some(key => !validNumber(weather.current[key]))) fail();
  for (const [section, fields, count] of [['daily', dailyFields, 7], ['hourly', hourlyFields, 168]]) {
    const values = weather[section];
    if (!Array.isArray(values?.time) || values.time.length !== count ||
        fields.some(key => !Array.isArray(values[key]) || values[key].length !== count || !values[key].every(validNumber))) fail();
    const expectedStep = section === 'hourly' ? 3600000 : 86400000;
    let previous;
    values.time.forEach(value => {
      if (typeof value !== 'string' || !(section === 'hourly' ? localTimestamp : /^\d{4}-\d{2}-\d{2}$/).test(value)) fail();
      const timestamp = Date.parse(section === 'hourly' ? `${value}+06:00` : `${value}T00:00:00+06:00`);
      if (!Number.isFinite(timestamp) || (previous !== undefined && timestamp - previous !== expectedStep)) fail();
      previous = timestamp;
    });
  }
  if (weather.hourly.time[0] !== `${weather.daily.time[0]}T00:00` ||
      !weather.daily.time.includes(weather.current.time.slice(0, 10))) fail();
  const unitChecks = {
    current: { temperature_2m: '°C', relative_humidity_2m: '%', precipitation: 'mm', wind_speed_10m: 'km/h' },
    hourly: { temperature_2m: '°C', precipitation: 'mm', precipitation_probability: '%', wind_speed_10m: 'km/h' },
    daily: { temperature_2m_max: '°C', temperature_2m_min: '°C', precipitation_sum: 'mm', precipitation_probability_max: '%' },
  };
  for (const [section, units] of Object.entries(unitChecks)) {
    if (Object.entries(units).some(([key, unit]) => weather[`${section}_units`]?.[key] !== unit)) fail();
  }
}
async function json(url, fetcher) {
  try {
    const response = await fetcher(url, { signal: AbortSignal.timeout(10000) });
    if (!response.ok) throw new Error('Upstream error');
    return await response.json();
  } catch (_) { throw new HttpError(502, 'Weather service is unavailable. Please retry.'); }
}
async function forecast(district, fetcher = fetch) {
  const name = text(district, 'District or town', 100);
  const key = name.toLowerCase();
  if (fetcher === fetch && cache.get(key)?.expires > Date.now()) return cache.get(key).data;
  // Dropdown places use reviewed coordinates, not the first fuzzy name match.
  // Custom town searches retain the Bangladesh-only geocoder.
  const preset = locations.find(place => place.name.toLowerCase() === key);
  let location = preset && { ...preset, admin1: preset.division, admin2: preset.sourceDistrict };
  if (!location) {
    const geoUrl = new URL('https://geocoding-api.open-meteo.com/v1/search');
    geoUrl.search = new URLSearchParams({ name, count: '10', language: 'en', format: 'json', countryCode: 'BD' });
    const geo = await json(geoUrl, fetcher);
    location = geo.results?.find(r => r.country_code === 'BD' && r.feature_code?.startsWith('PPL'));
  }
  if (!location) throw new HttpError(404, 'No matching Bangladesh location. Try a nearby town or district.');
  const url = new URL('https://api.open-meteo.com/v1/forecast');
  url.search = new URLSearchParams({ latitude: String(location.latitude), longitude: String(location.longitude),
    current: currentFields.join(','), daily: dailyFields.join(','), hourly: hourlyFields.join(','),
    timezone: 'Asia/Dhaka', forecast_days: '7', timeformat: 'iso8601',
    temperature_unit: 'celsius', precipitation_unit: 'mm', wind_speed_unit: 'kmh' });
  const weather = await json(url, fetcher);
  validateWeather(weather);
  const data = { location: { name: location.name, district: location.admin2 || null, division: location.admin1 || null },
    current: weather.current, daily: weather.daily, hourly: weather.hourly,
    current_units: weather.current_units, daily_units: weather.daily_units, hourly_units: weather.hourly_units,
    timezone: weather.timezone, utc_offset_seconds: weather.utc_offset_seconds,
    fetched_at: new Date().toISOString(), source: 'Open-Meteo', source_url: 'https://open-meteo.com/' };
  if (fetcher === fetch) {
    if (cache.size >= 100) cache.delete(cache.keys().next().value);
    cache.set(key, { expires: Date.now() + 10 * 60 * 1000, data });
  }
  return data;
}
module.exports = { forecast };
