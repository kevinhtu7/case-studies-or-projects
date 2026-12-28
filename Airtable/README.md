# WMG Music Insights: ADA Deal Performance

An Airtable base and Interface dashboard that takes a Spotify Top 200 chart, adds artist details and simulated advances, and shows which deals would earn their money back.

**[Read the full PDF write up](WMG_Music_Insights_ADA.pdf)**

> The advances are made up and the tracks stand in for an ADA catalog. Nothing here is real ADA deal data, and this is not an official WMG project.

![Dashboard summary](images/02_dashboard_summary.png)
![Dashboard charts](images/03_dashboard_charts.png)

## How the data moves

`source_data` → `tracks` → `artists_enriched` → Dashboard

| Step | What it holds |
|---|---|
| `source_data` | 200 chart rows from Kaggle: rank, artist, track, label |
| `tracks` | Track records linked to artists, with streams and forecasted revenue |
| `artists_enriched` | 126 artists with genre, region and a simulated advance |
| Dashboard | Totals, rankings, regions and ROI status |

## Key formulas

```
forecasted revenue = streams * 0.003
ROI = forecasted revenue / advance      (1.00 = advance fully recouped)
```

## Findings

An advance is paid to an artist, not to a song. The dashboard compares each track with its artist's full advance, so advances repeat for artists with several songs. Counting each advance once:

| Measure | Dashboard, by track | Corrected, by artist |
|---|---|---|
| Total advances | $34.29M | $18.27M |
| Forecasted revenue | $7.18M | $7.18M |
| Revenue per dollar advanced | $0.21 | $0.39 |
| Recouped | 2 of 200 tracks | 14 of 126 artists |

![Artists that earn back their advance](images/04_artists_recouped.png)

- 13 of the 14 artists that recoup have at least two songs on the chart.
- The streams cover one chart week set against full upfront advances, so a low ROI means "not recouped yet," not "bad deal."

## Files

| File | What it is |
|---|---|
| `data/` | The three Airtable tables as CSVs |
| `analysis.py` | Checks the tables and reproduces the corrected figures |
| `WMG_Music_Insights_ADA.pdf` | Full write up |

Run it with `pip install pandas`, then `python analysis.py`.

## Tools and data

Airtable (linked tables, lookups, formulas, multi select fields, Interfaces) and Python. Spotify weekly Top 200 chart data from Kaggle, which appears to be the week ending June 19, 2025.
