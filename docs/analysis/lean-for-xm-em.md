# Analys: Lean för xm och em

Datum: 2026-12-19, med beslut och rekommendation tillagda 2026-12-20 i avsnitt 14 och 15.
Status: undersökningen är klar. Två omgångar spikar och en red team-granskning. Avsnitt 1 till 13
beskriver läget den 19 december, innan felen i deciderna rättades. Inget är committat.

Frågan: kan Lean 4 användas för xm och em (a) som notation i stället för YAML, (b) för att
verifiera dem, (c) som språk för generatorn och tolken, givet principen att fabriken höjer
abstraktionsnivån så som en kompilator gör.

## 1. Kort svar

| Roll | Svar | Grund |
| --- | --- | --- |
| Notation i stället för YAML | Nej nu | Bedömning. Kriterierna utlöstes inte |
| Verifiera dokument | Nej, för dyrt | Bedömning. Varje fynd är en linterregel i C# |
| Verifiera decide-kroppar, spelen | Inte värt en stående andra kropp | Bedömning efter mätning |
| Verifiera decide-kroppar, verksamhetssystem | Ja, som referensmodell bredvid specen | Registrerat utfall, omgång två |
| Generator med C# som mål | Möjligt, inget skäl att flytta | Registrerat utfall |
| Generator med Lean som mål | Fungerar, men finns inte på .NET | Bedömning |
| xm-tolk i Lean | För tidigt | Det finns ingen härledning i C# att jämföra med |

Det viktigaste som kom fram handlar inte om Lean. En decide-kropp som klarar alla 54 tester i
`lob-ap`-specen kan betala en makulerad faktura. Spec-testerna är ett mycket tunnare orakel för
stratum 2 än texterna om fabriken antar. Se avsnitt 6 och 7.

## 2. Hur det undersöktes

Tre roller prövades var för sig: notation, domare och fabrik. Prediktioner och kill-kriterier
skrevs i `prototypes/lean/PROTOCOL.md` innan något byggdes. Sex spikar byggdes i Lean 4.36.0 med
samma regler som `chex-lean` och `factory-proofs`: ingen `sorry`, inget `axiom`, varningar som fel.
Tre läsare gick igenom em och xm, Lean-arbetet på chem och chex, och Lean-ekosystemet på webben.
En red team-agent utan del i arbetet angrep utkastet till slutsats, och dess två tyngsta
invändningar blev en andra omgång, registrerad i `PROTOCOL-2.md`.

| Spik | Mapp | Fråga |
| --- | --- | --- |
| S1 | `s1-em-check/` | Lean som domare över em-dokument och dialektens regler |
| S2 | `s2-em-dsl/` | BlindBudet som Lean-notation, kroppar i Lean, tester som satser |
| S3 | `s3-em-emit/` | Lean som generator med C# som mål |
| S4 | `s4-xm-interp/` | Lean som referenstolk för xm |
| S5 | `s5-lob-lean-first/` | Fakturadecidern i `lob-ap` skriven i Lean först, där ingen C# finns |
| S6 | `s6-differential/` | Lean-decidern och C#-decidern för BlindBudet på samma historiker |

Sammanlagt drygt 9 500 rader Lean. Alla sex spikar bygger rent när jag kör dem själv.

## 3. Notation

S2 skrev hela BlindBudet, 16 skivor och 40 tester, i en Lean-notation som liknar em.

| Mått | YAML | Lean | Kvot |
| --- | ---: | ---: | ---: |
| Rader, utan blanka och kommentarer | 766 | 297 | 0,39 |
| Byte | 24 802 | 17 823 | 0,72 |

- **Kill-kriterierna utlöstes inte.** Notationen är mindre, felmeddelanden pekar ut rätt element,
  och YAML går att skriva ut igen så att `em lint` godkänner den.
- **Lean fångar fel som lintern missar.** En odeklarerad prop i ett test ger fel i Lean och
  `OK` i `em lint`.
- **Kommentarerna försvinner** på vägen tillbaka, 149 rader. Där bor YAML-filens motiveringar.
- **Bara en beslutsmodell stöds.** `lob-ap` har två och går inte att uttrycka som notationen är
  byggd. Det är det enda i dokumentet den vägrar.
- **Radkvoten smickrar.** Lean-formen skriver props på en rad, upp till 118 tecken brett.

Nejet är en bedömning. Typade props och tester som satser betalar sig när kropparna de prövas mot
också är Lean, och de kan inte köra på .NET. ChronosHub har aldrig gjort Lean till notation. Ett
försök att skriva appdata som Lean-källa togs bort efter två dagar, och chem lämnade YAML för JSON
av maskinskäl, inte för Lean.

## 4. Verifiering

### Dokument

- **S1:** tre befintliga regler skrivna om i Lean stämmer med `em lint` på protokollets fyra
  dokument, tomt eftersom inget utlöses där. På `time-off` ger Lean två fynd som lintern missar:
  lintern slutar titta på ett test efter första felet, vilket dialekttexten inte säger.
- **S1:** en ny flerstegsegenskap, att ett fold-tests händelselista går att producera av
  dokumentets egna beslutstester, bröts av 0 av 31 fold-tester. Sundhetsbeviset tog 77 rader.
- **S4:** de registrerade kontrollerna hittade inget fel, men 30 iakttagelser som ingen linter
  rapporterar. I `lob-ap` har 14 celler av persona och fas ingen yta, 13 vyer låter olistade fält
  falla in som primära, och sex resesteg kan inte utföras av resans persona.

Kill-kriteriet för rollen är inte uppfyllt efter sin bokstav, eftersom S4 hittade saker. Jag
avvisar rollen på kostnad: varje fynd ovan är en linterregel på 20 till 40 rader C#, utan omväg
över JSON och med radnummer på köpet. Båda byggarna säger samma sak. Att en andra implementation i
vilket språk som helst hade gett samma fynd är en bedömning. Ingen har prövat det.

### Språkens egna regler

Ett litet ja. S1 byggde ett motexempel på 46 rader som `em lint` godkänner, där det enda beslutet
kräver ett tillstånd som bara det beslutets händelse kan skapa. Det är samma mönster som `Grounded`
i `factory-proofs`. Sådana motexempel är bra underlag när dialekten ska ändras.

### Decide-kroppar, spelen

S2 skrev `decide` och `evolve` för BlindBudet i Lean efter C#-koden och bevisade 75 satser.
Alla 40 spec-tester blev kärnkontrollerade satser.

| Egenskap, för varje nåbart tillstånd | Utfall |
| --- | --- |
| En poängsatt vinst ligger inom 0 till 100 | Bevisad |
| Ett överbud vinner aldrig och ger 0 | Bevisad |
| Alla vinnare lade samma bud, det högsta giltiga | Bevisad |
| Ett exakt bud ger exakt 10 | Bevisad, om budgivaren är spelare |
| En total blir aldrig negativ | Bevisad |
| Exakt tre slags indata får C#-koden att kasta | Bevisad |
| Ingen vinnare medför att alla bjöd över | Motbevisad på ett nåbart tillstånd |
| Varje budgivare är en spelare, och indexet stannar i leken | Båda motbevisade |

S6 mätte sedan gapet mellan handöversättningen och koden som körs.

| Mått | Utfall |
| --- | ---: |
| Slumpade historiker | 10 000 |
| Jämförda beslut | 317 626 |
| Beslut som skiljer | 0 |
| Tillstånd som skiljer | 0 av 291 102 |
| Celler av kommando och fas som övas | 28 av 28 |
| Körtid | 97 s |
| Rader testrigg utöver S2 | 705 |

- **Översättningen har inget fel där historikerna går.** Satserna säger därmed något om koden som
  körs, med testad och inte bevisad tilltro.
- **Jämförelsen är känslig.** Av tolv inplanterade fel i Lean-kroppen upptäcks tio inom 76
  historiker. De 40 gemensamma spec-testerna upptäcker fyra. Båda felaktiga avrundningsregler
  klarar alla 40 tester.
- **Ett inplanterat fel överlevde alla historiker**, eftersom generatorn aldrig skickade just den
  indatan. Likhet säger bara något om de indata generatorn gör.
- **Inte jämfört:** brutna belopp. Sjutton av de 175 budrundorna i den levande leken har ett brutet
  värde.
- **Kostnaden att hålla det vid liv** är tre handändringar varje gång decidern ändras:
  Lean-specen, Lean-kropparna och generatorns kommandopolicy.

Två förbehåll står kvar för spelen. Lean upptäckte inte felen: en läsare som fick frågan "vilka
invarianter gäller för alla indata?" hittade nästan alla först, i alla tre spelen, och två av dem
fick S2 i handen. Det Lean gav var visshet om att resten håller. För tre sällskapsspel är det
inte värt en andra kropp som hålls i takt för hand.

### Decide-kroppar, verksamhetssystem

S5 skrev fakturadecidern i `lob-ap` i Lean först, ur specen: 16 kommandon, 17 händelsetyper, nio
faser. Ingen C# finns, så inget är en översättning.

| Mått | Utfall |
| --- | --- |
| Spec-tester som kärnkontrollerade satser | 54 av 54, vid första bygget |
| Val som inget scenario låser | 85 efter registrerad räkneregel, 186 cell för cell |
| Invarianter bevisade för varje nåbart tillstånd | 7 av 8, utan tillagd hypotes |
| Bevisrader per rad kropp | 2,0 till 3,4 |
| Tid för hela spiken | Ungefär 45 minuter |

Kärnan är två kroppar som båda klarar alla 54 tester. B1 är skriven som en omsorgsfull ingenjör
skulle skriva den. B0 vägrar ett kommando för dess fas bara där ett test visar den vägran. Regeln
för B0 fastställdes innan något kördes.

| Invariant | B1 | B0 |
| --- | --- | --- |
| Den som skapade fakturan har aldrig attesterat den | Bevisad | Bevisad |
| En attesterad faktura har en attest bakom sig, inom attestantens gräns | Bevisad | Motbevisad: ett utkast schemaläggs för betalning utan attest |
| Makulerad och kasserad är slutgiltiga | Bevisad | Motbevisad: en makulerad faktura betalas, i åtta godtagna kommandon |
| Betald först efter attesterad och schemalagd | Bevisad | Motbevisad: nattkörningen betalar ett utkast |
| En kompensation har något att kompensera | Bevisad | Motbevisad: skuld återförs som aldrig bokats |

Sex invarianter håller för B1 och motbevisas för B0 med historiker på två till fyra kommandon.
Två ytterligare kroppar klarar också alla 54 tester:

- **En kropp vars huvudväg är död.** Inget utkast kan någonsin skickas in, eftersom vikningen
  aldrig sparar förfallodatum. Inget test viker det `DraftInvoice` ger ut och fattar sedan ett
  beslut på det.
- **En kropp vars vikning glömmer vem som skapade fakturan.** Samma person skapar, skickar in och
  attesterar, med alla vakter på plats. De 41 beslutstesterna får `createdBy` givet i tillståndet,
  och de 13 fold-testerna hävdar det aldrig.

Två fynd gäller specen själv, och kom av att skriva ner påståendet, inte av något bevis:

- **Attestregeln är smalare än sin egen kommentar.** Den jämför attestanten med den som skapade
  utkastet. Den som skickade in fakturan, eller skrev om dess belopp, får attestera den.
- **Betalkörningen betalar vyradens belopp, inte fakturans.** Ett test tvingar fram det, och
  tillståndet i testet har inget totalbelopp att jämföra med.

S5:s egen sammanfattning är att inget fel hittades av ett bevis allena. Slumpade historiker hade
hittat det B0 gör fel. Det ett test inte kan ge är den andra riktningen för B1: att attesten
överlever hur många varv som helst av spärr, släpp, återföring och omschemaläggning. För pengar och
behörighet är det påståendet en revisor vill ha.

Begränsningar: en författare vid ett tillfälle, invarianterna är byggarens läsning av vad
verksamheten menar, och B1 är inte bunden till någon kod som körs.

## 5. Fabrik

### Generatorn, med C# som mål

S3 skrev om generatorn i Lean. Commands, Events, Errors och Decider-skelettet blev byteidentiska
med Roslyn-generatorns utdata för alla tre spelen, 12 av 12 försökta filer, på 364 rader mot 310.
Testgeneratorn, 480 av generatorns 794 rader, försöktes inte.

Att lämna Roslyn kostar inkrementell generering i kompileringen, levande typer i editorn och
bygge med en verktygskedja. Vinsten är en sats om namn. Likhetskontraktet prövas genom att jämföra
byte, vilket språk som än skriver dem.

Två bifynd: generatorns utdata har radslut som följer plattformen, och två händelser med samma
namn i olika simbanor ger samma record två gånger utan att någon lintregel förbjuder det.

### Generatorn, med Lean som mål

S2:s elaborator genererar allt Roslyn-generatorn genererar: typerna, tillståndet, skyldigheterna
och testerna. En saknad kropp stoppar bygget som ett saknat fält, vilket motsvarar CS8795. Inget
av det hamnar på disk. Generatorn är 608 rader mot C#-generatorns 595.

Detta är kompilatoranalogin dragen till sin slutpunkt: ett språk, och kärnan som granskare. Det
spelar roll bara om det körande systemet är Lean. Enligt webbresearchen finns ingen
produktionsmogen väg från Lean in i .NET: ingen C#-backend, ingen C#-bindning, och ett
C-gränssnitt som dokumentationen kallar instabilt. Den uppgiften har jag inte kontrollerat själv.

### xm-tolken

Xmlang-paketet innehåller parser, modell och linter men ingen tolk, trots att README:n säger det.
Ytvalet i kvissig är handskrivet per spel och läser varken roller, `for`, `during`, `confirm` eller
`then` ur xm-filen.

- På det som står i dokumenten är Lean och C# överens: 580 av 580 fakta.
- På det specen härleder avviker den levererade koden i 23 av 57 lägen, lästa för hand ur C#-koden.
- Prosaspecen krävde 17 avgöranden innan en tolk gick att skriva. Nio är öppna. Listan står i
  `prototypes/lean/s4-xm-interp/DEFINITION.md`.

Det går inte att vänta med en referenstolk tills specen är klar. Det var arbetet med att skriva
tolkens definition som tog fram de 17 avgörandena.

## 6. Det som inte handlar om Lean

### Fel i deciderna, bekräftade genom körning

`prototypes/lean/edge-cases/edge.cs` kör dem mot den riktiga koden.

| Indata | Vad som händer | Når ut via webben |
| --- | --- | --- |
| Starta en pågående eller avslutad auktion | Godtas, budrundan backar eller fasen blir `Started` igen | Ja, start-endpointen har ingen fasvakt i något av spelen |
| Differensgissning 7e28 i Mer eller Mindre | Godtas, sedan kastar poängsättningen | Ja, med handskriven POST när kortets största värde är under hundra |
| Bud i lobbyn | `ArgumentOutOfRangeException` | Ja, ett 500-svar för avsändaren |
| Avsluta utan spelare | `InvalidOperationException` | Nej, växeln kontrollerar fasen |
| Bud från någon som aldrig gick med | Godtas, noll vinnare men ett betalt pris | Nej, spelar-id ligger i krypterad cookie |
| Vinnande bud 996 på 1000 | Vinnaren får 0, exakt bud ger 10 | Ja, i vanligt spel. Avsiktligt eller inte, inget test säger |

Inget utom det sista inträffar i vanligt spel. Värt att rätta är fasvakter på start och öppna, och
ett tak på gissningen. Reachbarheten via webben är läst ur endpoints, inte körd över HTTP. Det
positiva resultatet är större: för varje nåbart tillstånd är BlindBudets poängsättning rätt.

### Lintregeln som redan vet

`.emlang.yaml` stänger av `em-phase-transition-uncovered`. Påslagen pekar den ut just cellerna
ovan, till exempel `StartAuction` i fas `started` och `ended`. Antal tomma celler: 14, 17 och 14 i
spelen, 117 i `lob-ap`. Varje motexempel mot B0 i S5 sitter i en cell som regeln redan varnar för.
Regeln säger var, inte vad som händer där.

### Avdrift

- Fyra em-parsers har olika nyckeltabeller. Dialekttexten listar `err:` och `trg:`, parsern
  godtar `rej:` och `translator:`.
- `confirm: true` står på nio kommandon. Specen säger MÅSTE. Webbkoden läser det aldrig.
- `xm-phase-uncovered` avbryter när någon yta saknar `during`. Det gäller alla fyra dokumenten.
- CI kör ingen lint.

## 7. Kompilatoranalogin

Dina egna texter säger redan att stratum 2 inte tas upp av något specspråk, och att kvarvarande
kropp är "one of many bodies that pass the same scenarios". Analogin har aldrig sträckt sig dit, så
den brister inte där. Mitt första utkast formulerade det fel.

Det beläggen visar är hur många kroppar det rör sig om och hur olika de är. En decider vars
filhuvud säger "pure, total" kastar. I `lob-ap` lämnar scenarierna 85 val öppna, och bland
kropparna som klarar alla tester finns en som betalar makulerade fakturor och en där ingenting kan
skickas in. Konformanskontraktet för stratum 2 är alltså svagare än det behöver vara för att en
agent ska kunna skriva kroppen mot specen.

Möjliga åtgärder i em, ingen av dem kräver Lean:

- **En lintregel för props som ges men aldrig viks.** En prop som ett beslutstest ger i sitt
  tillstånd, och som inget fold-test hävdar, flaggas. Det hade fångat den glömda skaparen. Regeln
  följer dialektens linje att allt deklareras genom exempel.
- **Fyll matrisen av kommando och fas.** Redan planen enligt RFC emlang-0004. Kostnaden i
  `lob-ap` är 117 scenarier, och regeln har ingen väg från varning till fel.
- **"Vägras i alla andra faser" sagt en gång.** Det stänger matrisen billigt, men är en
  deklarerad form av det slag RFC emlang-0002 avvisade för att den driver isär. S5 är belägg på
  andra sidan av den avvägningen. Kräver en RFC.
- **Namngivna invarianter med prosa och pekare, utan predikat.** Elementet säger på
  verksamhetens språk vad som alltid gäller, och pekar ut de props det läser och de avvisningar som
  vaktar det. Det går att linta, och predikatet blir en handskriven skyldighet i stratum 2, på
  samma sätt som en saknad decide-kropp är CS8795 idag. Ett formellt predikat i specen vore det
  `when:`-språk RFC emlang-0002 avvisar. Kräver en RFC.

Ett genererat test med slumpade historiker går inte att härleda ur stratum 1 som det står idag.
Prop-typerna är fritext, så värdegeneratorerna måste skrivas för hand. S6 visar att en sådan
generator som känner tillståndet är det som gör nyttan, och att den är vanlig C#.

## 8. chem och chex

Lean används hos ChronosHub som modell och kontroll bredvid chex, aldrig som notation och aldrig i
bygge eller CI. Ungefär 45 000 rader för chex 0.2 raderades, och 14 300 rader för 0.3 skrevs på tre
dagar. Det uttalade målet är att Lean håller språkets enda referensdefinition och att den
levererade koden testas mot den. Det är en stående referensmodell, inte ett tillfälligt experiment,
och det är samma roll som S5 och S6 tillsammans pekar ut för em.

Det som går att föra över: mönstret "tom fyndlista medför egenskapen", granskningen av axiom, och
ditt eget guards-experiment. Det mätte att exempel pekar ut exakt en regel i 11,5 procent av
fallen. S5 är samma iakttagelse i em: 85 öppna val. Det som inte går att föra över: jordning av
`from`, eftersom em saknar härkomst per fält, och paritetsmåttet, eftersom xm saknar handskrivna
sidor.

## 9. Red team

Rapporten ligger i `prototypes/lean/REDTEAM.md`. Det här ändrades av den:

- Slutsatserna om kroppar vilade på ett spel. Det ledde till S5.
- Ingen hade mätt gapet mellan Lean-kroppen och C#-koden. Det ledde till S6.
- Kill-kriteriet för dokumentdomaren utlöstes inte efter sin bokstav. Nejet är en bedömning.
- Min slumpprob `fuzz.cs` skrevs efter S2 och med facit i hand. Den visar att slumpade historiker
  bekräftar kända fel, inte att de hade hittat dem.
- Jag kallade Dafny den direkta konkurrenten på en okontrollerad webbuppgift. Det är struket.
  Dafny är oprövat här.
- Formuleringen att kompilatoranalogin brister vid stratum 2 är struken.

## 10. Rekommenderad ordning

Från billigast till dyrast. Inget av de fyra första stegen kräver Lean.

1. **Bestäm om felen i avsnitt 6 ska rättas.** Fasvakter på start och öppna, tak på gissningen.
   Spec först: scenarierna saknas.
2. **Lägg fynden i lintern.** Given prop som aldrig viks, samma namn i två simbanor, linterns
   tidiga avbrott, och de fyra iakttagelserna från xm-spiken.
3. **Avgör de nio öppna punkterna i xm-prosan.** Därtill om en persona får ha två roller, eftersom
   värden också är spelare, och om `confirm` och rollklausulen ska implementeras eller strykas.
4. **Ta ställning till matrisen.** Antingen fylls den, eller så skrivs en RFC för en form som
   stänger den.
5. **Behåll en Lean-bänk bredvid språken, utanför bygget.** När en decider om pengar eller
   behörighet byggs på riktigt: skriv invarianterna som prosa först, sedan Lean-referensen, och bind
   den till C#-koden med en jämförelse av S6:s slag.

Det jag avråder från: Lean som notation, generatorn flyttad från Roslyn, och Lean i
anropsvägen.

Bedömningen ändras om det kommer en produktionsmogen väg från Lean till .NET, eller om
domänkärnan flyttar från .NET.

## 11. Prediktioner och utfall

| # | Prediktion | Min tilltro | Utfall |
| --- | --- | ---: | --- |
| P1 | Tre regler i Lean stämmer med `em lint` | 85 % | Föll, höll bara tomt |
| P2 | Flerstegsegenskapen bryts av något fold-test | 70 % | Föll, 0 av 31 |
| P3 | Sundhetsbevis under 250 rader | 75 % | Höll, 77 rader |
| P4 | Notationen högst 1,5 gånger YAML | 50 % | Höll, 0,39 |
| P5 | Alla tester som satser utan `native_decide` | 65 % | Höll, 40 av 40 |
| P6 | Minst fyra egenskaper bevisade | 70 % | Höll |
| P7 | Ett försök visar beteende inget test låser | 60 % | Höll, men två fynd var givna |
| P8 | Minst tre skillnader mellan Lean och C# | 90 % | Höll, 15 |
| P9 | Byteidentiskt för minst en spec | 75 % | Höll, 3 av 3 |
| P10 | Radantal inom 0,7 till 1,3 | 60 % | Höll, 1,17 |
| P11 | Tolken under 600 rader | 60 % | Höll, 270 |
| P12 | En skillnad beror på öppen prosa | 70 % | Höll, fyra slag |
| P13 | Ingen persona fastnar i spelen | 80 % | Höll, av annat skäl än angivet |
| P14 | Alla fakturatester som satser | 70 % | Höll, 54 av 54 |
| P15 | Minst tio val som inget scenario låser | 85 % | Höll, 85 |
| P16 | Minst tre invarianter bevisade | 60 % | Höll, sju |
| P17 | En invariant håller för en kropp och faller för en annan | 80 % | Höll, sex |
| P18 | Livscykelfakta med kärnans `decide` | 70 % | Höll |
| P19 | Lean och C# överens på 10 000 historiker | 55 % | Höll, 0 skillnader |
| P20 | Rigg under 400 rader, under två minuter | 60 % | Föll på rader, 705 |

## 12. Vad som inte gjordes

- Dafny, F* och modellkontroll med TLA+ eller Quint är inte prövade.
- Webbresearchens siffror är inte kontrollerade av någon annan i teamet.
- Avvikelserna mellan xm-specen och den levererade koden är lästa, inte körda.
- Fakturadecidern i Lean är inte bunden till någon C#, eftersom ingen finns.
- Notationen är inte utökad till två beslutsmodeller.
- Inget fel var rättat eller loggat den 19 december. De tre som nås via webben rättades dagen
  efter, se avsnitt 14.

## 13. Var allt ligger

Allt underlag finns under `prototypes/lean/`: protokollen, `BRIEFS.md` med vad varje medlem fick
veta, en `RESULTS.md` per spik, läsarnas rapporter i `research/`, de körda kantfallen i
`edge-cases/`, och `REDTEAM.md`.

## 14. Beslut 2026-12-20

Dina svar på avsnitt 10:

- Felen ska rättas. Gjort, se nedan.
- En persona får ha fler än en roll.
- Bakåtkompatibilitet, NuGet och versionering spelar ingen roll. xmlang är ett skyltfönster med
  en enda användare.
- Tänk greenfield. Tidigare RFC:er binder inte.

### Rättat, spec först

| Fel | Åtgärd | Spel |
| --- | --- | --- |
| Start godtogs i vilken fas som helst | Avvisas med `AuctionAlreadyStarted` eller `GameAlreadyStarted` när fasen inte är lobby | Alla tre |
| Bud eller lösning före start kastade | Ny avvisning `AuctionNotStarted` respektive `GameNotStarted` när fasen inte är `Started` | BlindBudet, Tänk Till Tusen |
| Obegränsad differensgissning låste rundan | `NormalizeDifference` är total, divisionen körs bara för 0 < värde < mx | Mer eller Mindre |

Åtta nya scenarier i specarna, en ny testklass `NormalizeDifferenceTests`, tre poster i
`specs/bugs.md`. Kantfallen i `prototypes/lean/edge-cases/edge.cs` ger nu avvisning i stället för
undantag eller omstart. Alla 335 tester är gröna, och `em lint` och `xm lint` är rena på de tre
specarna. Rättningarna är inte körda över HTTP.

### Medvetet kvar

- **Fem hål på decider-nivå som inte nås via webben:** avsluta eller avslöja på tomt tillstånd,
  bud från någon som aldrig gick med, nästa runda förbi den sista, index hämtat ur kommandot,
  och öppna ett spel som redan finns. De är just de celler som rekommendationen i avsnitt 15
  stänger genom generering. Att handskriva vakter för dem nu vore att fylla matrisen för hand
  innan beslutet är fattat.
- **Ett vinnande bud på 996 av 1000 ger 0 poäng.** Det är en designfråga, inte ett fel.
- **Lean-modellen av BlindBudet i `s2-em-dsl/` ligger nu två vakter efter C#-koden.** Det är
  första mätpunkten på vad det kostar att hålla en andra kropp i takt för hand.

## 15. Rekommendation utan hänsyn till historiken

En princip bär båda svaren: **exempel för det som kan hända, deklarationer för det som aldrig får
hända.** Ett scenario visar att något finns och hur det ser ut. Det kan inte säga "aldrig i någon
annan fas" eller "alltid mellan 0 och 100" utan att räkna upp allt. em har idag bara exempel. Det
är som ett språk med tester men utan typsystem.

### Matrisen av kommando och fas: stäng den med en deklaration

| Väg | Vad den kräver | Vad den ger |
| --- | --- | --- |
| A. Fyll med scenarier | 45 scenarier i spelen, 117 i `lob-ap`, och en handskriven vakt per cell | Renlärigt genom exempel. Ingen generering |
| B. Sluten värld, härledd | Ingen ny syntax: det inget scenario visar godtaget vägras | Genererade vakter, men vilken avvisning som ges står ingenstans |
| C. Deklarera livscykeln | Tre små tillägg på de element de gäller | Genererade vakter, genererad fasövergång, och en matris som går att läsa och linta |

Jag rekommenderar C. Skiss, inte färdig syntax:

```yaml
- s: Game
  absent: AuctionNotFound            # avvisningen när strömmen är tom
- c: StartAuction
  during: lobby                      # de faser där kommandot tas emot
  otherwise: AuctionAlreadyStarted   # avvisningen i alla andra faser
- e: Game / AuctionStarted
  phase: started                     # fasen händelsen leder till
```

- **Vad som blir genererat, alltså stratum 1:** de två första vakterna i varje `Decide`, i fast
  ordning, och fastilldelningen i `Evolve`. De sex vakter som skrevs för hand idag försvinner igen.
- **Vad lintern kan göra:** scenarierna måste stämma med deklarationen åt båda håll, varje
  tillåten cell måste ha ett lyckat scenario, och fasgrafen går att vandra. Nåbarhet, slutfaser
  och "betald först efter attesterad" blir linterfakta utan något bevis.
- **Vad det hade förhindrat:** alla fasfel som rättades idag, och samtliga sex invarianter som
  föll för den tillåtande kroppen i S5. Av de 186 öppna valen i `lob-ap` är 130 just sådana celler.
- **Vad som blir kvar för hand:** datavakter som "finns en nästa runda" och "är budgivaren
  spelare", vaktordningen efter de två första, och vad en händelse gör med resten av tillståndet.

Varför C före A: scenarierna i `lob-ap` visar redan exakt de 17 celler där ett kommando godtas.
De övriga 117 scenarierna skulle bara säga nej, ett i taget. Varför C före B: avvisningens namn
måste ändå stå någonstans, och en fas som står på elementet går att läsa. xm använder redan
`during` med samma betydelse för ytor.

Det som talar emot: det är en deklarerad form, och den kan driva isär från exemplen. Linten åt
båda håll är svaret på det. Fasen är heller inte hela vakten, så matrisen stänger en dimension och
inte fler.

Beslutsregel: om specen ska räcka för att en agent ska kunna skriva kroppen utan att du läser
den, välj C. Om em ska förbli ett rent exempelspråk är A det enda följdriktiga, till priset av
scenarierna och utan generering.

### Invarianter: ja, och med predikatet i specen

Här ändrar jag mig. I avsnitt 7 föreslog jag prosa och pekare utan predikat, och skälet var
hänsyn till en tidigare RFC. Utan den hänsynen är svaret ett annat, av ett skäl som väger tyngre:

**Oraklet måste ligga på specens sida.** Scenarierna står i specen, testerna genereras, och den
som skriver kroppen kan inte försvaga dem. Ett predikat som skrivs för hand av samma agent som
skriver kroppen har inte den egenskapen. Då vaktar räven hönsen.

Tre former av "aldrig", från billigast:

1. **Livscykeln**, enligt ovan. Kräver inget predikatspråk.
2. **Tillståndsinvarianter:** ett namngivet element med en mening på verksamhetens språk och ett
   litet predikat över tillståndets props. Jämförelser, medlemskap, implikation, fasvillkor, och
   "för alla" över en samling.
3. **Beslutslagar:** scenarier med variabler i stället för fixturer. "För varje attesterad
   faktura med belopp T: makulering ger en återföring på T." Samma form som dagens tester, med hål.

Skiss:

```yaml
- inv: ProfitWithinBounds
  of: Game
  says: En poängsatt vinst ligger alltid mellan 0 och 100
  holds: all lots.profits as p => p >= 0 and p <= 100
- inv: HoldRemembersWhereItCameFrom
  of: Invoice
  says: En spärrad faktura minns att den var inskickad eller attesterad
  holds: phase == onHold implies heldFrom in [submitted, approved]
```

Min läsning av de sexton egenskaper som S2 och S5 formulerade: ungefär hälften är rena
tillståndspredikat, en fjärdedel faller ut ur livscykeln, och en fjärdedel kräver beslutslagar
eller att tillståndet minns mer. Det är en uppskattning, inte en mätning.

- **Vad som genereras ur en invariant:** en kontroll i C# som körs efter varje godtaget beslut i
  ett genererat test med slumpade historiker, och ett påstående i Lean för de modeller där bevis
  är värt det.
- **Två förutsättningar:** typade props i stället för fritext, och att tillståndsposten
  genereras ur `s:`. Idag är den handskriven. Båda blir enkla när inget behöver vara
  bakåtkompatibelt.
- **Risken:** predikatspråket är den del som kan äta projektet. Det är din egen varning om MDA.
  Skyddet är att språket hålls slutet: behöver en invariant en funktion blir den en namngiven
  härledd prop, och den propens kropp skrivs för hand i stratum 2, som `TotalScore` gör idag.

### Vart "verifiera decide-kropparna" leder

Med livscykel, typade props och invarianter i specen blir kedjan den här:

1. Specen genererar ett Lean-skelett: typer, livscykel, invarianternas påståenden och testerna som
   satser. S2:s elaborator visar att det går.
2. En agent skriver kroppen och bevisen i Lean. Kärnan granskar.
3. En agent skriver kroppen i C#.
4. En genererad jämförelse kör båda på samma historiker. S6 visar att det går, och att riggens
   dyra del, kommandopolicyn, blir härledbar när livscykeln är deklarerad.

Du läser bara specen. Kärnan och jämförelsen läser resten. De uppmätta kostnaderna: S5 tog
ungefär 45 minuter agenttid för en fakturadecider med sju bevisade invarianter, och en jämförelse
på 10 000 historiker tar under två minuter.

Ordning, där varje steg står på egna ben:

1. Livscykeln deklarerad, vakter och fasövergång genererade, matrisen stängd.
2. Typade props och genererad tillståndspost.
3. Genererat test med slumpade historiker: totalitet och livscykel, på varje modell, utan något
   tillägg i specarna.
4. Invarianter med predikat, kontrollerade av testet i steg 3.
5. Lean-bänken: genererat skelett och påståenden. BlindBudet först, eftersom kropp och rigg redan
   finns. Sedan `lob-ap`, när den har en C#-decider.

De tre första stegen kräver inte Lean och ger mest per timme. Steg 5 är skyltfönstret.

### xm

- **Flera roller per persona:** `roles:` som lista. Värden får värd och spelare. Det löser 20 av
  de 23 lägen där den levererade koden avvek från specen i S4.
- **De nio öppna punkterna** i `prototypes/lean/s4-xm-interp/DEFINITION.md` avgörs i specen.
- **`confirm` och rollklausulen implementeras**, i en riktig härledning. Idag finns ingen.

### Eftersom NuGet och versioner inte spelar någon roll

Låt kvissig referera xmlang-källan direkt i stället för paket. Då blir en dialektändring och dess
tre specar en och samma ändring, och kortet om `local-nuget/` på tavlan försvinner. Det enda att
lösa är att Docker-bygget och CI behöver källan, till exempel som undermodul.

## 16. Lean, omgång tre och fyra (2026-12-20 till 21)

Avsnitt 15 byggdes steg för steg under två dygn. Loggen, huvudboken och alla förregistrerade
prediktioner står i `docs/analysis/examples-to-laws/REPORT.md`. Det här avsnittet säger bara vad
de två sista Lean-omgångarna ändrade i utredningens svar.

### Omgång tre: modellen en dag senare (S7)

Lean-modellen av BlindBudet hölls i takt med en dags ändringar i C#-koden: livscykeln deklarerad
och vakterna genererade, nu också av Lean-elaboratorn.

| # | Prediktion | Utfall |
| --- | --- | --- |
| P21 | De tre motbevisade egenskaperna blir satser | Föll, två av tre. Den tredje pekade ut en lek utan budrundor |
| P22 | "Fasen går aldrig bakåt" bevisas utan att öppna en kropp | Höll, för godtyckliga kroppar |
| P23 | Inget undantag går att nå | Höll |
| P24 | Första jämförelsen ger noll skillnader | Höll, 328 630 beslut |
| P25 | En underhållscykel kostar under 250 rader utanför bevis och 400 i bevis | Föll, 658 och 893 |
| P26 | Minst en sats från S2 är falsk idag | Höll, 13 av 75 |

Tilltron för varje rad står i `prototypes/lean/PROTOCOL-3.md`.

Det viktigaste fyndet gällde inte Lean. Beviset för att fasen aldrig går bakåt krävde ett faktum
som deklarationen saknade: en kropp ger bara ut händelser ur sin egen skiva. I Lean blev det
kroppens typ. Dagen efter blev det kroppens typ också i den genererade C#-koden (ADR 029).

### Omgång fyra: bänken genererad (S8)

Språket fick ett andra mål. `em lean` skriver en händelsemodell i Lean-notationen, och Lean
elaborerar det som skrivs.

| # | Prediktion | Min tilltro | Utfall |
| --- | --- | ---: | --- |
| P27 | Det genererade dokumentet elaborerar utan handredigering | 70 % | Höll, 54 av 54 scenarier som satser |
| P28 | Handskrivet utanför kroppar och bevis under 120 rader | 60 % | Föll med 7 rader, 127 mot 558 i S7 |
| P29 | S7:s 139 satser bygger med under 40 ändrade rader | 65 % | Höll, 0 rader |
| P30 | `lob-ap` under samma notation med under 80 rader | 50 % | Föll, 266 rader |
| P31 | Samma bevistext för båda dokumenten, och ett felmeddelande som namnger vad som går bakåt | 60 % och 35 % | Första halvan föll, andra höll |
| P32 | Appens genererade historiker kan spelas upp utan att ändra generatorn | 55 % | Höll |
| P33 | Noll skillnader i första körningen | 85 % | Höll, 414 745 beslut |
| P34 | Tre fjärdedelar av invarianterna översätts, och var och en avgörs på under 30 rader | 55 % | Alla 19 översattes. 13 krävde 641 rader nytt bevis |

Av de 19 invarianterna blev 16 satser om varje nåbart tillstånd. Tre motbevisades med korta spel:
två för att inget i specen säger att ett nytt id är nytt, den tredje för leken utan budrundor.
Appens test med slumpade historiker mötte samma två orsaker samma förmiddag, från andra hållet.

### Vad det ändrar i svaren

- **Verifiera decide-kropparna.** Avsnitt 5 sade att spelen inte är värda en stående andra kropp.
  Det gäller fortfarande vid varje ändring. Men cykeln kostar nu bara kropparna: när specen bytte
  hela sitt typsystem behövde ingen av de 139 satserna röras. Som något man kör när reglerna
  ändras är bänken billig nog att behålla.
- **Påståendet genereras, beviset gör det inte.** En invariant som en gammal sats redan täcker
  kostar en rad. En som säger något nytt om kropparna kostar en induktion över godtagna beslut.
- **Kostnaden att bevaka är språkets, inte modellens.** Två gånger på två dygn växte språket, och
  båda gångerna betalade Lean-notationen ungefär 400 rader. Det är priset för en andra
  implementation av dialektens mening, och C#-generatorn betalar samma pris.
- **Notationen var en notation för spel.** `lob-ap` visade nio antaganden: en modell per dokument,
  att varje modell har faser, att en händelse går in i högst en fas, att livscykeln bara går
  framåt.
- **Lean som granskare av designen.** Tre gånger gav beviset något tillbaka till specen: skivan som
  kroppens typ, förutsättningen "leken har en budrunda", och att nya id inte är nya.

För en decider om pengar eller behörighet är rådet att börja i invarianterna: skriv meningen i
specen och få tillbaka antingen en sats eller ett kort spel som bryter den.
