# LaundryLabel 2.0: návrh metadat pro App Store Connect

Texty pro obchod jsou od 27. 12. 2026 uložené v App Store Connect, ale nejsou odeslané k recenzi. Odvolání je odeslané 27. 12. 2026, čeká se na App Review Board. Texty popisují funkce podle tvých poznámek pro recenzenta a screenshotů verze 2.0 (7). Kód téhle verze v repozitáři není, takže je před odesláním zkontroluj proti aplikaci.

## English (U.K.)

### Subtitle (max. 30)

```text
Wardrobe & laundry planner
```

### Promotional Text (max. 170), beze změny

```text
Tap + on what you wear and the app keeps track of what needs a wash. It sorts your loads, suggests the programme and temperature, and shows the energy you save.
```

### Keywords (max. 100)

```text
clothes,closet,washing machine,basket,loads,wear,tracker,eco,energy,colour,care symbols,fabric,iron
```

### Description (max. 4000)

```text
LaundryLabel remembers what you wear, tells you when it needs a wash and plans the loads for you.

A WARDROBE THAT KNOWS WHAT NEEDS WASHING
• Save each garment with a photo, colour and care instructions.
• Tap + whenever you wear it. Once it has been worn as often as it should be washed, it moves to the laundry basket.

LAUNDRY PLANNER
• Splits the basket into machine loads by colour.
• Estimates how full the drum will be from the garment types and the capacity of your machine.
• Suggests the programme, temperature, spin speed and detergent for each load.

ECO OVERVIEW
• Keeps your wash history.
• Shows how many loads you washed at 30 °C or less and estimates the energy saved compared with washing at 40 °C.

ADD CLOTHES WITH OR WITHOUT A LABEL
• No label? Take a photo of the garment. The app suggests its type and colour, you pick the fabric.
• Got a label? The app reads the care symbols and explains them in plain words.
• If a symbol is read wrong, tap it in the photo and fix it. The app remembers your correction.

PRIVATE AND OFFLINE
• Everything runs on your device. Your photos and wardrobe are never uploaded.
• No account, no ads, no analytics.

LaundryLabel started as a student project at the Faculty of Economics, Technical University of Liberec, Czech Republic.

Note: Fabric-based advice is general and energy figures are estimates. If a garment has a label, always follow the label.
```

## Čeština

### Podtitul (max. 30)

```text
Šatník a plánovač praní
```

### Propagační text (max. 170)

```text
Ťukni na + u toho, co nosíš, a aplikace hlídá, co je potřeba vyprat. Rozdělí prádlo do várek, navrhne program i teplotu a ukáže ušetřenou energii.
```

### Klíčová slova (max. 100)

```text
prádlo,pračka,oblečení,koš,várky,barvy,teplota,úspora,energie,symboly,štítek,sušička,žehlení,bavlna
```

### Popis (max. 4000)

```text
LaundryLabel si pamatuje, co nosíš, pozná, kdy je čas prát, a naplánuje várky za tebe.

ŠATNÍK, KTERÝ VÍ, CO VYPRAT
• Ulož si každý kus s fotkou, barvou a pokyny k údržbě.
• Když ho máš na sobě, ťukni na +. Po tolika nošeních, po kolika se má prát, se sám přesune do koše na prádlo.

PLÁNOVAČ PRANÍ
• Rozdělí koš do várek podle barev.
• Podle druhu oblečení a kapacity pračky odhadne, jak bude buben plný.
• Ke každé várce navrhne program, teplotu, otáčky a prací prostředek.

EKO PŘEHLED
• Vede historii praní.
• Ukáže, kolik várek bylo na 30 °C nebo méně, a odhadne energii ušetřenou oproti praní na 40 °C.

PŘIDÁŠ OBLEČENÍ SE ŠTÍTKEM I BEZ NĚJ
• Štítek chybí? Vyfoť celý kus. Aplikace navrhne druh a barvu, ty vybereš materiál.
• Štítek máš? Aplikace přečte symboly a vysvětlí je lidsky.
• Když některý symbol přečte špatně, ťukni na něj ve fotce a oprav ho. Aplikace si opravu zapamatuje.

SOUKROMÍ A PROVOZ BEZ INTERNETU
• Všechno běží přímo v zařízení. Fotky ani šatník se nikam neodesílají.
• Žádný účet, žádné reklamy, žádná analytika.

LaundryLabel vznikl jako studentský projekt na Ekonomické fakultě Technické univerzity v Liberci.

Poznámka: Doporučení podle materiálu jsou obecná a údaje o energii jsou odhad. Pokud má oděv štítek, řiď se vždy štítkem.
```

## Odvolání k App Review Board (anglicky)

Odeslané 27. 12. 2026 v tomto znění přes formulář Apple Developer. Na jedno zamítnutí je jen jedno odvolání, znovu ho neposílej.

```text
Hello,

We would like to appeal the Guideline 4.3(a) rejection of LaundryLabel 2.0 (7), submission 19c834de-acc0-4eaa-bfb9-27549b7d0c6b.

LaundryLabel is not a repackaged app or a template. We wrote the Swift/SwiftUI code ourselves, use no third-party SDKs, and trained the app's three Core ML models ourselves (in Create ML and PyTorch). The app has not been submitted under any other developer account.

We understand that other apps read care labels. In version 2.0, reading a label is only one way to add a garment. The app is built around planning laundry from what the user actually wears:

1. Wear tracking: the user taps + after wearing a garment, and it moves to the laundry basket once it has been worn as often as it should be washed.
2. Load planning: the basket is split into loads by colour, the drum fill is estimated from the garment types and the machine capacity, and each load gets a programme, temperature, spin speed and detergent.
3. Eco overview: a wash history with the estimated energy saved compared with washing at 40 °C.
4. Garments without a label: the app suggests the type and colour from a photo, and the user picks the fabric.
5. Everything runs on the device, with no account and no server.

Our App Store description still focused on label reading and did not explain this. We have rewritten it to match the app.

We can provide the source code, the model training projects and a screen recording on request. If the Board still finds the app too similar, please tell us whether the concern is the binary, the metadata or the concept, so that we can address it.

Thank you,
Jan Košek
```
