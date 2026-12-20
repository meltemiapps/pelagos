# Adding fish, places and languages

Everything the app shows is made from plain text files in `tools/`. Nothing in `PelagosCore/Sources/PelagosCore/Resources/*.json`,
`App/Media/` or the String Catalogs is edited by hand.

## A fish

Add a block to `tools/data/fish_a.txt` or `fish_b.txt`, in the same shape as the others: one `@` line with id, scientific name, group,
habitat, regions, depth in metres, greatest usual length in cm, hazards, and the ids it eats or resembles, then the English and the Greek
name, look, story and tip. Write stories in your own words, and only facts you have a source for.

Then, in `tools/data/`:

```
python3 1_fetch.py     # GBIF and Wikidata
python3 2_media.py     # photos and videos from Wikimedia Commons, free licences only
python3 2b_video.py   # short clips, as listed in clips.txt
python3 3_build.py     # writes the files the app reads, and lists problems
```

`pick.json` names a better photo or video than the one found first, `"-"` means none. `names.txt` holds names that win over Wikidata.

## The JSON that the app reads

`fish.json` is a list of objects like this. `Library.decode([Fish].self, from:)` reads it, and `bash scripts/core-tests.sh` checks it.

| Field | Meaning |
| --- | --- |
| `id`, `scientific`, `order`, `family` | Short name in the app, and the Latin names |
| `group` | `breams bass tunas silver wrasses flatfish cods eels spiny curious rays sharks salmonids river` |
| `habitat` | `reef sand seagrass open deep estuary kelp river lake` |
| `regions` | `aegean mediterranean blacksea iberian atlantic nordic baltic rivers` |
| `depth`, `size` | Two numbers in metres, one in centimetres |
| `hazards` | `venom bite shock toxic deadly invasive` |
| `status` | IUCN category, or null |
| `eats`, `like` | Ids of other fish |
| `names` | Language code to name. `en` and `el` are required |
| `text` | `en` and `el`, each with `look`, `story` and `tip` |
| `seen` | Region to twelve digits from 0 to 3, January first |
| `photo`, `video` | `author`, `license` and `page` on Wikimedia Commons, or null |

## A place or a guide

`tools/data/places.txt` and `tools/data/articles.txt`, then `python3 3_build.py`.

## Translations

`tools/strings/<language>.txt` has the rows of `en.txt` in the same order, split by `|`. Keep `%lld` and `%@`. Then run
`python3 tools/strings.py`, which also prints every gap. Corrections from native speakers are very welcome.

## Rules that keep the promises

No networking, no location, no analytics, no accounts, no third-party packages. `scripts/audit.sh` and the app's tests fail otherwise.
