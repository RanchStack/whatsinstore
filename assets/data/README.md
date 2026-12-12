# Bundled data

`ca_places.json`: Canada's cities, towns and villages (population 500+), for
the location search. Each entry is `[name, province, latitude, longitude]`,
biggest first.

From [GeoNames](https://www.geonames.org/) (`cities500`), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The app credits
GeoNames under the city suggestions.

To refresh: download `cities500.zip` from https://download.geonames.org/export/dump/,
keep rows where the country is `CA`, map the province codes (01 = AB, 02 = BC,
03 = MB, 04 = NB, 05 = NL, 07 = NS, 08 = ON, 09 = PE, 10 = QC, 11 = SK,
12 = YT, 13 = NT, 14 = NU), drop duplicates of the same name in a province
(keeping the biggest), and sort by population.
