# Lean-retro: vad Lean tillförde

Datum: 2026-12-21. Underlag: åtta spikar under `prototypes/lean/`, fyra protokoll med 34
prediktioner skrivna i förväg, och den löpande rapporten
`docs/analysis/examples-to-laws/REPORT.md`. Utredningen i sin helhet står i
`docs/analysis/lean-for-xm-em.md`. Den här texten svarar på en enda fråga: vad var Lean värt?

## Kort svar

Lean var värt mest som frågeställare och som granskare, och nästan ingenting som det
utredningen först frågade om: notation, generator eller körande system.

Det största värdet var indirekt. En Lean-spik visade att två kroppar kan klara alla 54 tester
i en fakturamodell, där den ena betalar en makulerad faktura. Ur det kom principen som bar allt
arbete efteråt: exempel säger vad som kan hända, deklarationer säger vad som aldrig får hända.
Reparationen byggdes sedan helt utan Lean, i YAML och C#.

Det direkta värdet är mindre och går att räkna upp. Lean gav tre saker som inget test kan ge:
påståenden om varje nåbart tillstånd, lagar om varje tänkbar kropp, och bevis som pekar ut exakt
vilken förutsättning som saknas när de inte går igenom.

## Vad Lean gav, post för post

| Bidrag | Var | Vad det ledde till | Krävdes Lean? |
| --- | --- | --- | --- |
| Två kroppar klarar alla tester, en betalar en makulerad faktura. 85 val som inget scenario låser | S5 | Diagnosen, och hela körningen "från exempel till lagar" | Nej. Det krävdes en andra kropp skriven ur specen |
| Tre egenskaper motbevisade på nåbara tillstånd, och exakt tre slags indata som kastar | S2 | Felrättningarna den 20 december och de egna grindarna i deciderna | Delvis. En läsare med frågan "vad gäller för alla indata?" hittade nästan allt först |
| Poängsättningen är rätt för varje nåbart tillstånd | S2, S7 | Visshet. Ingen ändring | Ja |
| Lean-kroppen och C#-koden är överens: noll skillnader i tre körningar | S6, S7, S8 | Tilltro till att satserna gäller koden som körs. Idén till de genererade historikerna | Nej. Det krävdes en andra implementation och slumpade historiker |
| "Fasen går aldrig bakåt" kräver att en kropp bara ger ut sin egen skivas händelser | S7 | Skivan som typen för en decide-kropp, i den genererade C#-koden | Ja. Det var beviset som inte gick igenom |
| Förutsättningen "leken har en budrunda" | S7 | Avvisning vid öppning i två spel | Nej. De slumpade historikerna mötte samma tillstånd samma förmiddag |
| Inget i specen säger att ett nytt id är nytt | S7, S8 | Ditt beslut om att lita på omgivningen, och invarianten om unika spelar-id | Nej, av samma skäl |
| Nio lagar om livscykeln, bevisade för godtyckliga kroppar | S7, S8 | Samma lagar gäller nästa modell för en rad. `lob-ap` fick fem namngivna ställen där livscykeln går bakåt | Ja |
| 17 avgöranden som xm-prosan krävde innan en tolk gick att skriva, och 23 av 57 lägen där appen avvek | S4 | Härledningen i xm-paketet, roller som lista, konformanstestet | Nej. Det krävdes att någon skrev tolkens definition |
| Två fynd som lintern döljer, och 30 iakttagelser om xm-dokumenten | S1, S4 | Nya lintregler i C# | Nej. Varje fynd är en regel på 20 till 40 rader |
| Ett andra mål för språket, `em lean` | S8 | Biblioteket fick en enda läsning av scenariovärden, i stället för en per mål | Nej. Det krävdes ett andra mål, vilket som helst |

Fyra av elva rader krävde Lean. Resten krävde något som Lean råkade tvinga fram: en andra
implementation, eller att ett påstående skrevs ned så exakt att det gick att pröva.

## Det som bara Lean kunde ge

**Påståenden om alla tillstånd.** Ett test visar ett fall. De slumpade historikerna visar
hundratusentals. En sats säger alla. Tre sådana påståenden är värda något i sig:

- BlindBudets poängsättning är rätt för varje nåbart tillstånd.
- Inget undantag går att nå, för något kommando och någon omgivning.
- I fakturamodellen överlever attesten hur många varv som helst av spärr, släpp och återföring.
  Det är påståendet en revisor vill ha, och inget antal körningar ger det.

**Lagar om alla kroppar.** De nio lagarna om livscykeln är bevisade i en modul dit ingen kropp
når. De gäller alltså vilken kod någon än skriver. Inget test kan kvantifiera över kroppar som
inte finns än.

**Bevis som pekar ut den saknade förutsättningen.** Ett rött test visar ett motexempel. Ett bevis
som inte går igenom visar vilken hypotes som fattas. Tre gånger gav det något tillbaka till
specen: skivan som kroppens typ, leken med minst en budrunda, och att nya id är nya. Den första
hade ingen annan metod hittat, eftersom den handlar om vad en kropp skulle kunna göra och inte om
vad någon kropp gör.

## Det Lean inte gav

- **Notation: nej.** Lean-formen var mindre än YAML, men den betalar sig bara om kropparna också
  är Lean, och de kan inte köra på .NET.
- **Generator: inget skäl.** Lean skrev byteidentisk C# för alla tre spelen. Att lämna Roslyn
  hade kostat inkrementell generering och levande typer i editorn, för en sats om namn.
- **Körande system: finns inte.** Ingen produktionsmogen väg från Lean in i .NET hittades.
- **Felen i sig.** S5:s byggare skrev det själv: inget fel hittades av ett bevis allena. Felen
  hittades när påståendet skrevs ned, eller när en andra kropp skrevs.

## Vad det kostade

| Mått | Värde |
| --- | ---: |
| Spikar | 8 |
| Rader Lean i omgång ett och två | drygt 9 500 |
| Rader Lean i S7 | 4 272 |
| Rader Lean i S8, varav genererade | 7 055, varav 1 900 |
| Förregistrerade prediktioner i de fyra protokollen | 34 |
| Höll, föll, delade | 25, 7, 2 |

- **En underhållscykel för hand var dyr.** När appen ändrade 69 rader C# och 246 rader spec
  kostade det 658 rader Lean utanför bevis och 893 i bevis. Fem rader Lean per rad som appen
  ändrade.
- **Med genererad spegel kostar en cykel bara kropparna.** När specen bytte hela sitt typsystem
  ändrades två rader i kropparna och ingen rad i de tre bevisfilerna.
- **Språkets tillväxt kostar varje gång.** Två gånger på två dygn växte dialekten, och båda
  gångerna betalade Lean-notationen omkring 400 rader. Det är priset för en andra implementation
  av vad dialekten betyder.
- **Bevis är fortfarande handarbete.** Av 19 invarianter följde sex ur gamla satser på några
  rader. De andra tretton kostade 641 rader nytt bevis, och två gånger måste beviset gå tillbaka
  och läsa koden det handlade om.
- **Väntetid.** Omkring en tredjedel av S7:s timme var väntan på byggen, på en maskin med ont om
  minne.

## Ärligt om tillskrivningen

Det är lätt att ge Lean äran för det processen gjorde.

- **De två mest värdefulla spikarna kom ur red team-granskningen**, inte ur den ursprungliga
  planen. S5 och S6 fanns för att en granskare utan del i arbetet påpekade att slutsatserna
  vilade på ett spel och att ingen hade mätt gapet mellan Lean-kroppen och koden.
- **Förregistreringen gjorde resultaten trovärdiga.** Sju prediktioner föll, och de står kvar.
  Utan dem hade "Lean hittade felen" varit en efterhandsberättelse.
- **Min egen slumpprob skrevs med facit i hand.** Den visade att slumpade historiker bekräftar
  kända fel, inte att de hade hittat dem. Det var de genererade historikerna, byggda senare och
  förutsagda i förväg, som visade det på riktigt.
- **Mycket av värdet är värdet av en andra implementation.** Två oberoende läsningar av samma spec
  avslöjar vad specen lämnar öppet, vilket språk den andra än skrivs i. Lean lade till att den
  andra läsningen också går att bevisa saker om.

## Läget idag

Lean-spikarna ligger efter specarna sedan kvällens beslut. Sex händelser har fått ett fält till,
en vy är borttagen, och id-källan upprepar sig inte längre. Ingen har hållit modellen i takt, och
det är i sig ett svar: för tre sällskapsspel betalar ingen det underhållet frivilligt.

Det som lever kvar i produkten kräver inte Lean: den deklarerade livscykeln, typerna,
invarianterna, de slumpade historikerna, skivan som kroppens typ, härledningen i xm. Lean var
ställningen runt bygget och är inte en del av huset.

## Rekommendation

1. **Behåll bänken utanför bygget, och kör den när reglerna ändras.** `em lean` gör spegeln, så en
   omgång kostar kropparna och de bevis som beskrev de gamla kropparna.
2. **Håll den inte i takt för spelen.** Låt S7 och S8 stå som daterade belägg. Uppdatera dem bara
   om BlindBudets regler ändras på ett sätt som invarianterna inte fångar.
3. **Använd den på riktigt första gången en decider handlar om pengar eller behörighet.** Börja i
   invarianterna: skriv meningen i specen och få tillbaka antingen en sats eller ett kort spel som
   bryter den. Bind sedan kroppen till C#-koden med jämförelsen över de genererade historikerna.
4. **Mät språkets kostnad.** Varje ny nyckel i dialekten kostar i C#-generatorn och i
   Lean-notationen. Om den andra kostnaden börjar bromsa språket är det bänken som ska stå
   tillbaka.

## Om vi gjorde om det

- **Börja med S5 och S6.** En kropp skriven ur specen, och en jämförelse mot koden som körs. De
  två gav diagnosen och tilltron. Notationen och generatorn kunde ha väntat eller utgått.
- **Skriv invarianterna som meningar först.** Flera fynd kom av att formulera påståendet, före
  något bevis. Det steget är billigt och kräver inget verktyg.
- **Generera spegeln från dag ett.** Den handskrivna spegeln av specen var den största onödiga
  kostnaden, och den som fick S7:s prediktion om kostnad att falla med mer än en faktor två.
- **Behåll förregistreringen och granskaren.** De kostade lite och bar mest.
