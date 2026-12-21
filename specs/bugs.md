# Bug List

Loggade buggar i samma anda som `tasks.md`. Mall för nya poster:

```
- [ ] **Kort titel** — `var` (fil:rad)
  - Förväntat: …
  - Faktiskt: …
```

## Buggar

- [x] **En auktion kunde öppnas på en lek utan budrundor och fastnade sedan för alltid**: `DecideOpenAuction` (BlindBudet, `Decider.Impl.cs`)
  - Förväntat: en auktion har minst en budrunda. En lek utan budrundor avvisas när auktionen öppnas.
  - Faktiskt: decidern godtog en lek utan budrundor. Auktionen gick att starta, aktuellt index blev 0 i en tom lek, och sedan avvisades varje kommando för alltid: bud och avslöjande med `NotCurrentLot`, nästa med `LotNotResolved`, avsluta med `LotsRemain`. Ingenting kastade och inget intervall bröts, så slumphistorikerna var gröna över det, och läget stod bara fastnålat som en öppen fråga i `ContextEdgeTests`. Fix: ny avvisning `AuctionPackEmpty` ("Leken har inga budrundor.") med scenario i specen. Katalogens parser vägrar en fil utan rader, så felet nåddes inte via sajten, men decidern känner sin kontext och inte katalogen. Hittad 2026-12-21 av den första invarianten i specen, "once an auction has started, the current lot is a lot of the deck", på dess första körning: bruten i 16 av 400 historiker, på tre beslut (öppna, gå med, starta). Samma tillstånd som Lean-modellen pekade ut dagen innan (`an_empty_deck_has_no_current_lot`). ADR 028.

- [x] **Ett spel kunde öppnas utan pussel och fastnade sedan för alltid**: `DecideOpenLobby` (Tänk Till Tusen, `Decider.Impl.cs`)
  - Förväntat: ett spel har minst ett pussel. Om kontexten inte delar ut något pussel avvisas spelet när det öppnas.
  - Faktiskt: decidern godtog en tom uppsättning pussel. Spelet gick att starta, aktuellt index blev 0 i en tom uppsättning, och sedan avvisades varje kommando för alltid: svar och rättning med `NotCurrentRound`, nästa med `RoundNotScored`, avsluta med `RoundsRemain`. Ingenting kastade och inget intervall bröts. Fix: ny avvisning `PuzzleSetEmpty` ("Inga pussel kunde skapas.") med scenario i specen. Pusslen delas nu ut innan spelets id:n skapas, så ett avvisat spel förbrukar inga id:n. Spelets egen generator delar alltid ut så många pussel som den blir ombedd om, så felet nåddes inte via sajten. Hittad 2026-12-21 av invarianten "once a game has started, the current round is a round of the set" på dess första körning: bruten i 21 av 400 historiker, på tre beslut. ADR 028.

- [x] **En värd som gick med i sitt eget spel låste det**: `PostJoin` / `GetJoin` (alla tre spelen, `AuctionEndpoints.cs`, `GameEndpoints.cs`, `TankEndpoints.cs`)
  - Förväntat: den som redan är med i ett spel (värden som öppnade det, eller en spelare som har gått med) går inte med en gång till från samma telefon. Hon skickas till spelet.
  - Faktiskt: anslutningsformuläret ritades för alla, även för värden i hennes eget spel, och en POST från en klient som redan hade en identitet i spelet kördes som vilken anslutning som helst. Under ett annat namn blev det en ny spelare, och kakan med identiteten skrevs över. För värden: samma telefon ritades sedan spelarens lobby ("Du är med! 🎉"), spelet visade en spelare för mycket och ingen kunde starta det, eftersom ingen klient längre var värd. För en spelare: hennes första plats blev kvar som en spelare ingen svarar för, och då kan ingen runda avslutas (alla har aldrig svarat). Det räckte att skanna QR-koden en gång till och skriva ett annat namn. Felet fanns före resolvern (ADR 027). Fix: skalet vägrar. En klient som redan har en identitet i spelet får inte formuläret (`GET /join` svarar 302 till spelet), och hennes POST kör ingenting, lägger inget i strömmen och svarar med `HX-Redirect` till spelet (`AuctionSurfaces.AlreadyIn`, `GameSurfaces.AlreadyIn`, `TankSurfaces.AlreadyIn`). Varken händelsemodellen eller decidern ändras: anslutningskommandot bär ett namn och ingen identitet, så bara skalet, som har kakan, vet att klienten redan är med (ADR 023: skalet för kommandot till dess ström). Resolvern ger fortfarande värden och spelaren formuläret, eftersom båda har spelarrollen. Skalets regel är snävare än dokumenten, inte emot dem. Test: `AlreadyInTheGameTests` (12 av 15 föll på koden som den stod). ADR 027, tillägget.

- [x] **En utomstående fick veta att hon var med**: `Rendered` / `GetGame` (alla tre spelen, `AuctionEndpoints.cs`, `GameEndpoints.cs`, `TankEndpoints.cs`)
  - Förväntat: den som bara har länken till ett spel och varken har öppnat det eller gått med är inte spelare. Enligt xm-specifikationen (raden Unidentified viewer) visas hon bara ytor som inte är `for:` någon persona, och i ett spel där det går att gå med skickas hon till anslutningsformuläret.
  - Faktiskt: i lobbyn ritades spelarens lobby (`LobbySpelare`, som är `for: [Spelare]`) för alla som inte var värden. En utomstående som öppnade spelets sida, eller vars start-POST avvisades, fick rubriken "Du är med! 🎉" och "Väntar på att Martin startar auktionen…", fast hon inte var med. Fix: vilka kommandon en tittare får och vart hon hör hemma frågas nu av xm-paketets resolver (`XmResolver`, Xmlang 0.9.3) i stället för att stå i koden. Utan persona i en lobby skickas hon till anslutningsformuläret: spelets sida svarar 302 till `/join`, och skärmfragmentet (även svaret på en avvisad POST) svarar med `HX-Redirect` dit. Anslutningsformuläret ritas dessutom avstängt med avvisningens text när spelet har startat eller är slut ("Auktionen har redan startat.", "Auktionen är redan slut."), där det förut ritades som om det gick att gå med. Kvar, med avsikt: i ett startat spel ser en utomstående rundan utan formulär, och på rundresultatet fortfarande spelarens resultatyta. Resolverns svar där var väntesidan, vars rubrik säger "Ditt bud är lagt ✓", eftersom ytan `Väntan` var deklarerad för ingen särskild. Det rättades samma dag: `Väntan` är nu `for: [Värd, Spelare]` i de tre xm-specarna, och resolvern och appen är överens utom på rundresultatet. Vad en åskådare ska se där är ägarens beslut. Test: `ViewerWhoIsNobodyTests` (15 av 24 föll på koden som den stod), `XmConformanceTests`. ADR 027.

- [x] **Ett spel kunde öppnas på ett tomt frågepaket och kastade sedan vid första svaret**: `DecideOpenLobby` (Mer eller Mindre, `Decider.Impl.cs`)
  - Förväntat: ett spel har minst en fråga. Ett paket utan frågor avvisas när spelet öppnas.
  - Faktiskt: decidern godtog ett paket utan kort. Spelet gick att starta, och första svaret (`SubmitDirection` eller `SubmitDifference`) indexerade en tom lek: `ArgumentOutOfRangeException`. Katalogens parser vägrar en fil utan rader, så felet nåddes inte via sajten, men decidern känner sin kontext och inte katalogen. Fix: ny avvisning `QuestionPackEmpty` ("Frågepaketet har inga frågor.") med scenario i specen. Hittad av de genererade slumphistorikerna (`Histories.g.cs`, ADR 026) 2026-12-20, på fyra beslut: öppna, gå med, starta, svara. Känd sedan tidigare som X-MEM6 i `prototypes/lean/edge-cases/predicted.cs`.

- [x] **Två kortvärden som ligger längre isär än ett decimaltal rymmer kastade**: `DecideScoreDifference`, `QuestionSelection.BandOf` (Mer eller Mindre, `Decider.Impl.cs`)
  - Förväntat: facit räknas ut för varje kort som typen tillåter.
  - Faktiskt: `Math.Abs(a - b)` gav `OverflowException` för till exempel `decimal.MaxValue` och -1. Det hände på två ställen: när frågan rättades, och redan när spelet öppnades om urvalet av frågor behövde räkna kortets svårighetsband. Fix: `Decider.Distance`, ett avstånd som aldrig kastar och som stannar vid `decimal.MaxValue` (ett sådant avstånd är ändå minst hundra procent av det största värdet, så facit blir 100 som förut). Inget kort i katalogen är i närheten: det största värdet är 480 000 000. Hittad av de genererade slumphistorikerna 2026-12-20. Det första stället var känt som X-MEM7, det andra fanns inte i någon tidigare förutsägelse.

- [x] **Rättningen kastade när två spelare hade samma id**: `DecideScoreRound` (Tänk Till Tusen, `Decider.Impl.cs`)
  - Förväntat: `Decide` kastar aldrig.
  - Faktiskt: rättningen byggde en uppslagstabell per spelar-id (`ToDictionary`) och kastade `ArgumentException` om id-källan hade delat ut samma id två gånger. Fix: lösningen spelas upp per spelare i loopen, utan tabell. Öppen fråga till ägaren: två spelare med samma id är fortfarande en och samma identitet för resten av tillståndet, se `ContextEdgeTests`. Hittad av de genererade slumphistorikerna 2026-12-20, vars id-källa upprepar ett id en gång på hundra.

- [x] **En lösning vars produkt inte ryms i ett heltal godtogs med fel värde**: `SolutionValidator.Apply` (Tänk Till Tusen, `Puzzles.cs`)
  - Förväntat: varje mellanresultat är ett positivt heltal, och det uppnådda värdet är minst 1 (`reachedValue: int (1..)` i specen).
  - Faktiskt: plus och gånger räknades i 32 bitar. 65536 × 65536 blev 0 och 46341 × 46341 blev negativt, och en lösning som slutade där godtogs och rättades med uppnått värde 0 eller -196608. Fix: summa och produkt räknas i 64 bitar och avvisas (`InvalidSolution`) om de inte ryms i ett heltal, med scenario i specen. Spelets egna tal (1 till 100) når inte dit: sex av dem ger som mest 937 500 000. Hittad av de genererade slumphistorikerna 2026-12-20, som första brutna intervallag på en händelse.

- [x] **Vem som helst kunde starta spelet och gå vidare till nästa runda**: `PostStart` / `PostNext` (alla tre spelen, `AuctionEndpoints.cs`, `GameEndpoints.cs`, `TankEndpoints.cs`)
  - Förväntat: bara värden kan starta spelet och gå vidare. Knapparna ritas bara för värden, och xm-specifikationen säger att ett kommando bara visas för den vars roll får skicka det.
  - Faktiskt: regeln gällde bara knapparna. Start- och nästa-endpointen körde kommandot åt alla som kände till anslutningskoden, utan att fråga vem som skickade. En medspelare, eller en utomstående som bara hade länken från QR-koden, kunde starta någon annans spel eller hoppa till nästa runda: anslutningssidan delar ut en giltig antiforgery-token till vem som helst, så länken räckte. Fix: ett ställe per spel säger vem som får skicka vad (`AuctionSurfaces.MaySend`, `GameSurfaces.MaySend`, `TankSurfaces.MaySend`). Ytorna ritar ett kommando bara för den som får skicka det, och endpointen kör det bara för samma person. En avvisad POST kör ingenting och svarar med avsändarens egen skärm, som en POST utan identitet alltid har gjort. Samma fel i det som ritades: den som öppnade ett startat spel utan att vara med fick svarsformuläret (bud, gissning, lösning), fast hennes POST aldrig gjorde något. Hon ser nu rundan utan formulär. Test: `ConfirmDisabledSendersTests` (31 av 49 föll på koden som den stod), `WhoMaySendTests`. ADR 024.

- [x] **Startknappen gömdes när bara värden var med**: `LobbyHost` (alla tre spelen, `AuctionSurfaces.cs`, `GameSurfaces.cs`, `TankSurfaces.cs`)
  - Förväntat: ett kommando som skulle avvisas just nu visas avstängt med avvisningens text, aldrig dolt enbart på grund av läget (xm-specifikationen, raden Enablement).
  - Faktiskt: med en spelare i lobbyn fanns ingen knapp alls, och en fotrad sa "Behöver minst 2 spelare · 1 ansluten(a)". Villkoret `Players.Count >= 2` stod i presentationskoden, en andra kopia av deciderns regel. Fix: lobbyn frågar decidern (en torrkörning av startkommandot på det tillstånd som ritas, ingenting sparas) och ritar knappen avstängd med etiketten för `NotEnoughPlayers` under: "Det behövs minst 2 spelare." Fotraden och `canStart` är borta. ADR 024.

- [x] **`confirm: true` i xm-dokumenten gjorde ingenting**: `ActionForm.razor`, `specs/*.xm.yaml`
  - Förväntat: ett kommando med `confirm: true` skickas först när användaren har sagt ja, med frågan från etiketten `$confirm`.
  - Faktiskt: nio kommandon bar `confirm: true` (starta, nästa och avsluta i varje spel), inget dokument hade en `$confirm`-etikett och ingen kod läste nyckeln: formuläret postade direkt. Fix: start frågar nu med webbläsarens egen bekräftelse (`hx-confirm`) och texten från `$confirm`: "Starta auktionen? Sedan kan ingen fler gå med.", "Starta omgången? ..." och "Starta spelet? ...". De sex `confirm: true` på nästa och avsluta är strukna. De var aldrig produktens bedömning, och en dialog i varje runda är just det `confirm` inte får bli. ADR 024.

- [x] **Index från kommandot indexerade leken direkt**: `DecidePlaceBid` / `DecideRevealLot` (BlindBudet), `DecideRevealDirection` / `DecideScoreDifference` (Mer eller Mindre), `DecideSubmitSolution` / `DecideScoreRound` (Tänk Till Tusen)
  - Förväntat: ett kommando som pekar ut en runda godtas bara för den runda som pågår.
  - Faktiskt: indexet togs från kommandot utan kontroll. Ett index utanför leken gav `ArgumentOutOfRangeException`, och ett bud eller en lösning på en senare runda godtogs och låg kvar tills rundan kom. Fix: ny avvisning `NotCurrentLot` / `NotCurrentQuestion` / `NotCurrentRound`. En runda som redan är avslöjad svarar som förut (`LotAlreadyResolved`, `DirectionAlreadyRevealed`, `QuestionAlreadyScored`, `RoundAlreadyScored`), och det svaret kommer först. Förutsagt i `docs/analysis/examples-to-laws/proposals/types-and-invariants.md` avsnitt 4.8, kört i `prototypes/lean/edge-cases/predicted.cs` 2026-12-20.

- [x] **Nästa runda godtogs när som helst**: `DecideAskNextLot` / `DecideAskNextQuestion` / `DecideAskNextPuzzle` (alla tre spelen, `Decider.Impl.cs`)
  - Förväntat: nästa runda kommer efter en avslutad runda, och bara om det finns en till.
  - Faktiskt: kroppen hade ingen vakt alls, grinden fanns bara i skalets kugghjul. Nästa före avslöjandet hoppade över rundan, och nästa efter den sista flyttade aktuellt index utanför leken. I Mer eller Mindre kastade sedan nästa svar, eftersom det indexerar leken med aktuellt index. Fix: `LotNotResolved` / `QuestionNotScored` / `RoundNotScored` när den pågående rundan inte är klar, `NoNextLot` / `NoNextQuestion` / `NoNextPuzzle` när ingen följer.

- [x] **Avsluta godtogs medan rundor återstod**: `DecideEndAuction` / `DecideEndGame` (alla tre spelen, `Decider.Impl.cs`)
  - Förväntat: ett spel avslutas när sista rundan är klar.
  - Faktiskt: kroppen hade ingen vakt, så ett avslut mitt i spelet gav en slutställning utan de rundor som var kvar. Fix: `LotsRemain` / `QuestionsRemain` / `RoundsRemain` så länge den pågående rundan inte är klar eller en till följer.

- [x] **Bud och lösning från någon som inte är med godtogs**: `DecidePlaceBid` (BlindBudet), `DecideSubmitSolution` (Tänk Till Tusen)
  - Förväntat: bara en spelare i spelet kan lägga bud eller låsa en lösning, som Mer eller Mindre redan krävde med `PlayerNotInGame`.
  - Faktiskt: spelar-id:t kontrollerades inte. I BlindBudet räknades en utomståendes bud med när budrundan avgjordes: det kunde vara det högsta giltiga budet, och då stod budrundan utan vinnare men med ett betalt pris över noll. Fix: `PlayerNotInAuction` respektive `PlayerNotInGame`, först av alla vakter i kroppen.

- [x] **Ett avslutat spel svarade att det inte hade startat**: livscykeln i de tre specarna (`otherwise:` i `specs/*.em.yaml`)
  - Förväntat: ett kommando som kommer för sent får ett svar som säger just det.
  - Faktiskt: `otherwise:` var ett enda namn per kommando. Bud, svar och kugghjulskommandon på ett avslutat spel avvisades med `AuctionNotStarted` / `GameNotStarted` ("Auktionen har inte startat."), och gå med och starta med `AuctionAlreadyStarted` / `GameAlreadyStarted`. Fix: `otherwise:` som avbildning från fas till avvisning, och ny avvisning `AuctionAlreadyEnded` / `GameAlreadyEnded`. Tre scenarier ändrade: "cannot start an ended auction" och "cannot start an ended game" i två specar.

- [x] **Start godtogs i vilken fas som helst**: `DecideStartAuction` / `DecideStartGame` (alla tre spelen, `Decider.Impl.cs`)
  - Förväntat: start är ett lobbybeslut. En omskickad start-POST ska avvisas.
  - Faktiskt: vakten kollade bara "finns" och "minst två spelare". Start på ett pågående spel backade aktuell runda till index 0, och start på ett avslutat spel satte fasen till `Started` igen. Start-endpointen har ingen egen fasvakt. Fix: `AuctionAlreadyStarted` / `GameAlreadyStarted` när fasen inte är lobby, med två scenarier per spel i specen. Hittad 2026-12-19, körd i `prototypes/lean/edge-cases/edge.cs`.

- [x] **Bud och lösning före start kastade**: `DecidePlaceBid` (BlindBudet), `DecideSubmitSolution` (Tänk Till Tusen)
  - Förväntat: ett svar i lobbyn avvisas med en namngiven avvisning.
  - Faktiskt: skalet skickar aktuellt index, som är -1 före start, och decidern indexerade listan med det: `ArgumentOutOfRangeException` och ett 500-svar. Fix: ny avvisning `AuctionNotStarted` respektive `GameNotStarted` när fasen inte är `Started`, samma mönster som Mer eller Mindre redan hade.

- [x] **Obegränsad differensgissning låste rundan**: `Decider.NormalizeDifference` (Mer eller Mindre)
  - Förväntat: en för stor gissning klampas till 100, som specen säger.
  - Faktiskt: gissningen är ett obegränsat decimaltal från formuläret. `value / mx * 100` gav `OverflowException` för en jättegissning när kortets största värde var under hundra, efter att gissningen redan godtagits, så frågan kunde aldrig rättas. Fix: funktionen är total, divisionen körs bara för 0 < värde < mx. Test: `NormalizeDifferenceTests`.

- [x] UI-bugg. efter att en fråga besvarats fås korrekt riktning och korrekta värden, vilket är jättebra! men i fallet med Danmark vs Norge så överlappar de, dvs "Norge · 5.5 miljoner invånare" överlappar med "Danmark · 5.9 miljoner invånare". formodad lösning: ett html-element, ej två, men inspektera och tänk själ därom!

- [x] språkbruk: "din gissning är ställd" --> "du har gissat"

- [x] språkbruk: "Lås riktning" --> "Gissa!"

- [x] det behövs ingen enhet (tex 'meter') under slidern — framgår av frågan

- [x] språkbruk: "Spelledaren går vidare strax…" --> "Spelledaren visar strax nästa fråga…"


- [x] **Död 6-teckens-join-kod visas i värd-lobbyn** — `LobbyHostScreen.razor`
  - Förväntat: visad kod går att skriva in för att gå med.
  - Faktiskt: inget konsumerar den korta koden — `Resolve` kräver hela 32-teckens-Guiden (`Guid.TryParse`), enda vägen in är QR/full-URL. Att skriva in koden gav "Spelet hittades inte". Fix: tog bort visningen (QR + full-URL räcker).

- [x] **Samma sak förekom flera gånger i samma spel (Globen ×3)** — `QuestionSelection.PickBalanced` (Decider.cs)
  - Förväntat: ingen sak ska dyka upp mer än en gång bland ett spels 21 frågor.
  - Faktiskt: band-urvalet shufflade utan sak-spärr; den 1085-korts live-packen är tung på populära saker (Eiffeltornet ×22, Globen ×11) → slumpen landade samma sak 2–3×. Fix: runtime-spärr i `PickBalanced` (varje itemA/itemB högst 1×/spel, best-effort) + sak-frekvensrapport & `cap`-kommando i `tools/pack.cs` för offline-kurering.

- [x] **Poängtavlan beskär "Total" på smala telefoner** — `playful.css` / `ResultsScreen.razor`
  - Förväntat: hela tabellen, inkl. Total-kolumnen, ryms inom kortramen på alla telefoner.
  - Faktiskt: 6-kolumnstabellen rymdes precis vid `.wrap` 560px → spillde över kortet och klipptes på smalare skärmar. Fix: ren CSS — `@media (max-width: 559.98px)` staplar `.scoreboard` till per-spelare-block (rad 1 = rank · namn · total, rad 2 = rond-celler som etiketterade chips via `data-label` + `::before`); ≥560px oförändrad tabell.

- [x] **Poängtavlans rader ser trasiga ut på telefon — totalen slängs till högerkanten** — `playful.css` / `ResultsScreen.razor`
  - Förväntat: varje spelarrad ser likadan ut oavsett namnlängd; total packad direkt efter namnet.
  - Faktiskt: i `@media (max-width: 559.98px)` är varje `<tr>` `display:flex; flex-wrap:wrap` och `.who` hade `flex:1`. När ett namn är långt nog att första chippen ("Mer eller Mindre ✓…") inte ryms på rad 1 wrappar chippen → rad 1 har bara rank+namn+total + massa tomrum som `.who{flex:1}` glupskt äter → totalen slängs till ytterkanten. Korta namn (Nils/Sven) ser fina ut, "Martin" (längst) trippar wrappen varje spel. Inte tittar-specifikt. Fix: ren CSS — tog bort `flex:1` från `.scoreboard .who` (namn+total packas vänster) + `.scoreboard .who + .round { flex-basis: 100%; }` tvingar första chippen till egen rad (chip 2+3 wrappar ihop på nästa). Deterministiskt för alla namnlängder; ≥560px oförändrad tabell.

- [x] **Långt egennamn spiller utanför kortet på riktningsknapp** — `playful.css` / `QuestionScreen.razor`
  - Förväntat: långa ord ("Washingtonmonumentet") ryms inom knappen/kortet, snyggt avstavat.
  - Faktiskt: ordet i `.dirbtn` (halv kolumn, grid 1fr 1fr) fick inte plats och stack ut förbi kortramen. Fix: ren CSS — `hyphens: auto` + `-webkit-hyphens: auto` på `.dirbtn` och `h1` (svensk avstavning via `<html lang="sv">`), `overflow-wrap: break-word` som skyddsnät om inget bindestreckställe finns.

- [x] **Inaktuell test: `CreateGame_RedirectsHostToTheLobbyShell` röd** — `GameEndpointsTests.cs:119`
  - Förväntat: testen grön; den verifierar att värd-lobbyn renderar join-länken.
  - Faktiskt: testen kräver `/games/{code}/join` i plain `/state`-svaret, men committen "clickable join URL + copy-to-clipboard" gjorde länken progressivt avslöjad — `LobbyHostScreen.razor:8` visar den bara `@if (Model.ShowJoinUrl)`, vilket slås på först när pollen anropar `/state?url`. Funktionen funkar; testen påstår ett gammalt kontrakt. Fix: assert mot `/state?url` (där join-URL:en faktiskt renderas), inte plain `/state`.

- [x] **För lite ämnesvariation — 4 av 7 frågor handlade om börsvärde** — `QuestionSelection.PickBalanced` (Decider.cs)
  - Förväntat: en spelomgång ska sprida sig över olika frågetyper (`fråga`-kategorier), inte domineras av en.
  - Faktiskt: urvalet balanserade bara på svårighetsband + sak-distinkthet; inget spärrade samma `questionText`-kategori. Loggor-mini (7 frågor, 6 kategorier) kunde landa 4 börsvärde-frågor. Fix: runtime-ämnescap i `PickBalanced` — varje distinkt `questionText` högst `ceil(count / antal distinkta kategorier)` ggr/spel (best-effort, samma mönster som sak-spärren).

- [x] **Otydlig riktning — temporala "före/efter"-årtalskort** — pack-CSV:erna (`otydlig-rikting.webp`)
  - Förväntat: frågans jämförelseord pekar samma håll som [Mer]/[Mindre] så en familj kan enas om svaret.
  - Faktiskt: kort som "Inträffade Stockholms blodbad före eller efter Gustav Vasas trontillträde?" (1520 vs 1523) jämför *när* mot fasta [Mer]/[Mindre] — större årtal = senare = *mindre* länge sedan, en inverterad osynlig mappning, OCH sakA höll det mindre årtalet (konventionsbrott). Omöjligt att gissa rätt utan dold regel. Fix: skrev om kort med äkta magnitud (regeringslängd/ålder/höjd/antal) och ersatte rena temporala årtalskort med icke-temporala magnitud-kort i alla tre packen (antal bevarat 1085/1085/175). Ny `tydlighetsgranskare`-agent + stilguide-sektion "Otydlig riktning" fångar mönstret framåt.

- [x] **TTT fel poäng #3: alla spelare fick Nådde 3 · Poäng 100** — `TankEndpoints.Parse` (TankEndpoints.cs:147, `fel-poäng-#3.jpg`)
  - Förväntat: varje spelares faktiskt nådda tal och `min(|nådd − mål|, 100)`-poäng.
  - Faktiskt: klienten postar camelCase (`{steps, answerIndex}`) men servern deserialiserade UTAN options → case-sensitive PascalCase band INGET → `SolutionDto(Steps: null, AnswerIndex: 0)` → tyst `Solution([],0)` = lås `Numbers[0]` (3) för alla → 100 poäng för alla. Domäntesterna passerade aldrig JSON-gränsen, därför gröna. Fix: `JsonSerializerOptions.Web` + `Steps is null`-vakt (malformed → avslag, aldrig fejk-lösning). Regressionstest `TankSolutionParseTests` låser payload-form ↔ options-kontraktet.

- [x] **Steg 2 frågar i enheten men spelaren svarar i procent** — `QuestionScreen.razor` (stage 2, `741940416_..._n.jpg`)
  - Förväntat: frågan och svaret på gisskärmen är i samma skala.
  - Faktiskt: steplabeln var kortets `differensfråga` ("Hur många centimeter skiljer det?") men slidern visade aldrig ett tal, bara "≈ NN%" — spelaren gissade i praktiken en andel men avkrävdes enheten. Fix: 0-100-ramen — steplabeln genereras: "Om {MER} är 100, var hamnar {MINDRE}?" (logo-om-finns), korta stapeln visar "≈ NN", höga "100". Ren presentation: hidden input postar fortfarande rått slidervärde, servern normaliserar som förut. `DifferencePrompt`/`Unit` städade ur `QuestionVm` (domänen + CSV-kolumnen `differensfråga` orörda).

  ## Loggor
  - [x] Mer eller Mindre – Loggor (alla åldrar 1) --> Mer eller Mindre – Loggor – alla åldrar
  - [x] Mer eller Mindre – Loggor (blandat 1) --> Mer eller Mindre – Loggor
  - [x] loggorna ska inte skalas om. ser helt förfärligt ut! kolla skärmdumpen scaled-logos-bug.png! — `.dirbtn`/`.twobars-legend` är flexcontainrar (`align-items: stretch`) som tänjde `<img>` till full bredd medan `max-height` klippte höjden → distordrade loggor. Fix: `.logoimg` får `align-self: center` (ingen sträckning) + `object-fit: contain` i playful.css.
  - [x] spelet "Mer eller Mindre" ska vara placerat högst upp, ej längst ned — katalogen sorterade rent ordinalt på slug (`mer-eller-mindre` hamnade sist). Fix: `FileSystemQuestionPackCatalog` pinnar `mer-eller-mindre` först, resten alfabetiskt.

