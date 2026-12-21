---

kanban-plugin: board

---

## Planerat

- [ ] Åskådartavla: en storskärmsvy för rummet. Den som öppnar spelets länk utan att vara med får en egen vy gjord för att ses på håll (aktuellt kort, vilka som har svarat, rundresultat, ställning) i stället för spelarens skärmar utan formulär. Kräver en åskådarpersona i xm-specarna och egna ytor; idag ser en icke-medlem spelarens rundresultat (beslut 2026-12-21)
- [ ] Feedback-kanal: spelet saknar kontaktmöjlighet helt. Minsta version = mailto/formulär på slutskärmen (Final standings) för alla tre spelen
- [ ] Loading states: `hx-indicator`/`.htmx-request`-CSS på gissa/bjud/lös-knapparna så dubbelklick och "hände nåt?" försvinner
- [ ] Dela-CTA på slutskärmen (ShareButton finns bara i katalogerna) ; mätning av share-klick kräver ett eventverktyg först (ADR 021 släppte Plausible-eventen)
- [ ] Coverage-metrik: coverlet + CI-tröskel, billigaste kvarvarande ACMM-signalen (docs/analysis/acmm.md §Upgrade path)
- [ ] ACMM L4 Adaptive: andra slutna loopen, `tools/pack.cs` band-trösklar auto-rejectar kandidater i stället för att rapportera (acmm.md §L4)
- [ ] SEO content-backlog: per-pack-/temasidor + intern länkning mellan content-sidorna (specs/seo-geo.md §6) + ev. /mattespel-landningssida
- [ ] GSC-uppföljning: följ "spel som 0-100" / "alternativ till 0-100"-queries, utvärdera om 0-100-vinkeln drar trafik (seo-geo.md §7)
- [ ] Lean MVP: knapp "köp detta spel som app till en engångskostnad precis som en fysisk kortlek", mät klick innan nåt byggs (kräver ett eventverktyg, ADR 021)
- [ ] Logisk nästa lokala marknad (ej blott språk, utan land/kultur: t.ex. Sverige OCH svenska)
- [ ] emlang 0.5.0 följdarbete: SpecModel/TestModel-alias `err`/`exception` → `rej`/`rejection`, CLAUDE.md + specs/CLAUDE.md (`t:` = Translator, `x:` = Rejection); när nuget.org har 0.5.0/0.6.1: ta bort local-nuget/ + källraden i NuGet.config


## Igång



## Färdigt

- [x] Beslut 2026-12-21, decidern litar på sin omgivning för nya id: den genererade id-källan i historiktestet är en räknare och upprepar sig inte, och invarianten "spelar-id är unika" är deklarerad i de tre em-specarna. En anslutning som återanvänder ett id bryter meningen vid namn i 400 av 400 historiker per spel; 998 tester gröna
- [x] Lean-retro 2026-12-21: docs/analysis/lean-retro.md, vad Lean tillförde av värde. Elva bidrag post för post med frågan om Lean krävdes (fyra av elva), vad bara Lean kunde ge, vad det kostade, och en rekommendation
- [x] Pushat och deployat 2026-12-21: "från exempel till lagar" ligger på main i både kvissig.se och xmlang. Linux-CI kördes först via pull request i båda repona; CI och deploy gröna på main
- [x] Från exempel till lagar 2026-12-21: appen ligger på språkversion 0.9.5, både generatorn och webbprojektet. Generatorns egen läsning av scenariovärden är borttagen (bibliotekets används), härledda egenskaper deklareras av generatorn så att en saknad kropp inte kompilerar, och historiktestet har en krok för en andra decider. `local-nuget/` håller bara 0.9.5 och de globala verktygen `em` och `xm` är 0.9.5; 995 tester gröna
- [x] Beslut 2026-12-21, specen följer produkten: värden (och bara värden) skickar "nästa" och "avsluta" (ADR 031). Initiativtagaren i de sex skivorna är värden, de sex händelserna bär `hostPlayerId`, och processorns att-göra-vy är borttagen ur de tre em-specarna. Lintvarningarna i xm-filerna och undantaget i webbskalet är borta. Kvar: sex fästa rader i konformanstestet av ett mindre skäl (en knapp eller två på värdens resultatskärm)
- [x] Beslut 2026-12-21, rundresultatet är till för alla: ytan `RundresultatSpelare` har ingen `for:`-rad i de tre xm-specarna. Den som har länken men inte är med ritas det härledningen säger i alla 26 ögonblick av ett spel, inget fäst. Språkets särregel för en betraktare utan persona togs bort igen (en regel för alla)
- [x] Från exempel till lagar 2026-12-21: avsnitt 16 i den svenska utredningen (docs/analysis/lean-for-xm-em.md) om Lean-omgång tre och fyra, med utfallet för prediktionerna P21 till P34 och vad de ändrar i utredningens svar
- [x] Från exempel till lagar 2026-12-21, språkuppföljningen i xmlang: tolv ändringar som byggarna bad om. En betraktare utan persona flyttas bara av det ingen särskild orsakar; lintinfo för en yta som säger något om läsaren men är till för ingen; ett `x:`-steg som namnger en livscykelavvisning är ett fel; varning för en invariant som inget tillstånd kan pröva; en enda läsning av scenariovärden i biblioteket; lintern kraschar inte längre på ett enum-värde som standardvärde i ett postfält. xmlang: 792 tester gröna (647 före)
- [x] Från exempel till lagar 2026-12-21, steg 2b: enum, poster, tillstånd och vyer genereras ur `types:` i de tre em-specarna (ADR 030), 54 handskrivna deklarationer borta och de nio handskrivna filerna gick från 1 539 till 1 035 rader; testet som vaktade glapp mellan spec och kod med reflektion är borttaget; generatorn ligger på `Emlang 0.9.3`; 972 tester gröna
- [x] Från exempel till lagar 2026-12-21, steg 4: invarianter deklarerade på tillståndet i de tre em-specarna (23, 19 och 20 meningar), predikaten genereras och kontrolleras efter varje godtaget beslut i varje slumpad historik (ADR 028); BlindBudet och Tänk Till Tusen vägrar öppna på ett tomt paket (`AuctionPackEmpty`, `PuzzleSetEmpty`); skivan är typen för en decide-kropp, så fel avvisning eller fel händelse kompilerar inte (ADR 029); 943 tester gröna
- [x] Från exempel till lagar 2026-12-21, xm i appen: `Xmlang 0.9.3` med härledningen (`XmResolver`); de tre xm-specarna har `roles:` och värden håller både värd- och spelarrollen; vem som visas och får skicka ett kommando kommer ur härledningen i stället för tre handskrivna switchar (ADR 027); konformanstest över 57 lägen (51 stämmer, 6 fästa: nästa och avsluta); den som bara har länken får anslutningsformuläret i stället för "Du är med!"; 842 tester gröna
- [x] Från exempel till lagar 2026-12-21, steg 1b, 2a och 3: generatorn läser specen genom `Emlang`-biblioteket och en spec som inte lintar bygger inte (ADR 025); de tre em-specarna typade med `types:`, 76 props med intervall; ett test med slumpade historiker genereras per spel ur det specen deklarerar (ADR 026), 22 till 26 handskrivna rader per spel; första körningen hittade fyra fel som inget exempel visade (tomt frågepaket, decimalavstånd som spiller över, två spelare med samma id, produkt räknad i 32 bitar), rättade spec först; 747 tester gröna. Logg: docs/analysis/examples-to-laws/REPORT.md
- [x] Från exempel till lagar 2026-12-20, steg 1 och 1c: livscykeln deklarerad i de tre em-specarna (`during`/`otherwise`/`enters`/`absent`), vakter och fasövergång genererade (ADR 022); deciderna vaktar sina egna grindar, 14 nya avvisningar, 33 scenarier (ADR 023); avvisningstexterna flyttade från tre `Describe`-switchar till xm-etiketter; xm-specens tre löften hållna: bekräftelse före start, start inaktiverad med sitt skäl, bara värden kan skicka start och nästa (ADR 024). Logg: docs/analysis/examples-to-laws/REPORT.md
- [x] Decider-fel 2026-12-20: start avvisas utanför lobbyn (alla tre spelen), bud och lösning avvisas före start (`AuctionNotStarted`, `GameNotStarted`), `NormalizeDifference` är total; spec först med scenarier, tre poster i specs/bugs.md. Hittade i Lean-undersökningen (docs/analysis/lean-for-xm-em.md)
- [x] .NET 11 GA 2026-12-19: SDK 11.0.101 (global.json utan prerelease), release-images i Dockerfile, CI utan preview-kvalitet, `LangVersion preview` + nightly-feeden borttagna; 315 tester gröna, re-deployad
- [x] Analytics 2026-10-17: Cloudflare Web Analytics i stället för Plausible (provperioden slut, betalplan krävs); speltratten borttagen (ADR 021 ersätter 008)
- [x] xmlang-repot: 10 stale tester (7 Emlang + 3 Xmlang) rättade efter Rejection/Translator-omdöpningarna (a6c6f4e), taggarna emlang-v0.5.0 / xmlang-v0.6.1 flyttade dit, båda Release-workflows gröna
- [x] Xmlang 0.6.0 → 0.6.1 + Emlang 0.5.0 via local-nuget/ (packat ur taggat xmlang-källträd, Docker-restore-lagret kopierar mappen); em 0.5.0 / xm 0.6.1 som globala verktyg; 315 tester gröna, em lint OK
- [x] Mobile-friendly CSS: mobile-first `.wrap` 560px, viewport meta, telefon-bugfixar i bugs.md, PWA narrow-screenshot
- [x] Error handling UI: `htmx:responseError` → `#error-banner` i MainLayout
- [x] ACMM full Level 3 (measured, CodeHealth-gate = första slutna loopen; verdict 2026-07-02 i docs/analysis/acmm.md)
- [x] Create ticket board (BOARD.md, Obsidian Kanban); open items moved here from specs/tasks.md + seo-geo.md
- [x] xmlang v0.6 migration of all three xm specs (confirm and then judgments)
- [x] Adopt the emlang decider dialect + bring Emlang.Generators in-repo (src/Emlang.Generators; ADR 016-018)
- [x] Rename specs to `<game>.em.yaml`, guarded by MEM ArchitectureTests
- [x] Emlang extraction to github.com/MartinRL/xmlang: NuGet Emlang + Emlang.Generators + Emlang.Cli (`em lint`), kvissig cutover (ADR 020)
- [x] xm runtime interpreter live for all 3 games (Xmlang NuGet, XmCatalog fail-fast, closed Field vocabulary)
- [x] Värden väljer rundantal 4-21 (MEM + Tänk Till Tusen, RoundCountOutOfRange)
- [x] Tänk Till Tusen (spel #3): spec → Decider → web shell, difficulty familj/klassisk/svår (specs/tank-till-tusen-tasks.md)
- [x] BlindBudet (spel #2): full stack from spec, 175-lot mini pool, ADR 015 entydigt santVärde (specs/blindbudet-tasks.md)
- [x] Mini decks à 175 kort: hundraser, elbil, fotboll, loggor (med källa per kort)
- [x] Prod decks à 1085 kort: familj + alla-aldrar via fragesattare→faktagranskare→sprakgranskare→tydlighetsgranskare
- [x] Tvåstegsraket: riktning först (-10), sedan slider i 0-100-ramen; inga råvärden på gisskärmen (tasks.md Phase 11)
- [x] Analytics: Plausible Cloud (traffic + server-side gameplay funnel)
- [x] SEO/GEO: /spel-som-0-100, sitemap, llms.txt, Google Search Console (specs/seo-geo.md)
- [x] CodeHealth gate CH ≥ 9.4 (Stop hook + CI)
- [x] Deploy: fly.io from GitHub Actions, kvissig.se + www via Cloudflare DNS, certs (tasks.md Phase 10)
- [x] PWA manifest + screenshots, favicon, % on slider, round # in scoreboard (tasks.md Phase 9)
- [x] Mer eller Mindre core: domain, Decider, GWT, CSV catalog, repository, projections, endpoints, Razor + HTMX (tasks.md Phase 1-8)
- [x] specs/bugs.md: 20 bugs logged, all fixed


## Arkiv

- [ ] Feature-flagging för WIP-kortlekar: täcks av mini-pack-konventionen (175 kort, `mini` i slug = konceptskala), återuppliva om en deck behöver döljas helt
- [ ] ACMM level 5/6: explicit icke-mål (acmm.md: "solo weekend project, not a 24/7 CNCF dashboard")




%% kanban:settings
```
{"kanban-plugin":"board"}
```
%%
