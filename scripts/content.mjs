// All site content lives here, in English and Polish.
// Edit this file, then run: node scripts/build.mjs
//
// Optional fields are simply left out until you have them. The build hides
// anything that is missing, so nothing half-finished shows on the live site:
//   - assets/cv-en.pdf / assets/cv-pl.pdf: the "Download CV" button appears once the file exists
//   - project.cover: path to a WebP thumbnail, e.g. "/assets/img/shiba/cover.webp"
//   - project.gallery: list of { src, alt } WebP screenshots
//   - project.links: add { kind, url } entries as you get them
//   - contact.playDev: Google Play developer page URL
//   - Code sample: save your best script as scripts/snippets/<slug>.lua (or .cs, .py).
//     That folder is git-ignored. Only the start goes on the site (about 60% of a short script, 100 of 400 lines).
//     Optional project.codeNote: { en, pl } one line on what the script does.
//   - project.highlights: list of { src, caption: { en, pl } } for hand-drawn art,
//     sketches, concept art, etc. Put images in assets/img/<slug>/ as WebP.

export const site = {
  url: "https://albertcynarzewski.github.io",
  name: "Albert Cynarzewski",
  email: "albert2g07@gmail.com",
  links: {
    studio: "https://piegeon.de",
    itch: "https://piegeon-studios.itch.io",
    linkedin: "https://linkedin.com/in/albert-cynarzewski",
    youtube: "https://www.youtube.com/@Piegeon-Studios",
    playDev: "https://play.google.com/store/apps/dev?id=8822070114594190568",
  },
  hero: {
  },
};

// Text used by the page templates.
export const ui = {
  en: {
    htmlLang: "en",
    title: "Albert Cynarzewski | Unity & Roblox Game Developer",
    description:
      "Unity and Roblox game developer from Bydgoszcz, Poland. 4 mobile games on Google Play, a Roblox game with ~100M visits. Open to Unity, game developer and mobile roles.",
    nav: { games: "Games", featured: "Featured in", about: "About", contact: "Contact" },
    langSwitch: "PL",
    langSwitchLabel: "Polska wersja",
    role: "Unity & Roblox Game Developer",
    pitch:
      "I build games from the first line of code to the store listing. 4 mobile games on Google Play, a Roblox game with ~100M visits.",
    seeGames: "See my games",
    downloadCv: "Download CV",
    contact: "Contact",
    location: "Based in Bydgoszcz, Poland. Open to remote work.",
    heroCaption: "Every Second You Get Older, the Roblox game I led: your avatar gets older every second.",
    heroAlt: "The same Roblox avatar at age 2, age 99, and a hidden final form marked with question marks.",
    stats: [
      { value: "~100M", label: "visits on the Roblox game I led" },
      { value: "4", label: "games shipped on Google Play" },
      { value: "~100", label: "Roblox games built since 2018" },
      { value: "13.7M", label: "subscribers on the biggest channel that played my game" },
    ],
    featuredTitle: "Featured games",
    featuredLead: "Best first, each with a video, my role and the numbers.",
    moreTitle: "More projects",
    moreLead: "Smaller games, tools and side projects.",
    pressTitle: "Featured in",
    pressLead: "Big creators played my games on their channels.",
    aboutTitle: "About",
    skillsTitle: "Skills",
    certsTitle: "Certifications & Courses",
    contactTitle: "Contact",
    contactLead: "Open to Unity, game developer and mobile roles in Bydgoszcz or remote. Email is fastest.",
    copy: "Copy",
    copied: "Copied",
    email: "Email",
    playVideo: "Play video",
    viewProject: "View project",
    views: "views",
    playing: "playing",
    hudAge: "Your age",
    watch: "Watch",
    subs: "subscribers",
    backHome: "All projects",
    myRole: "My role",
    challenge: "The challenge",
    built: "What I built",
    result: "Result",
    screenshots: "Screenshots",
    reviewsTitle: "Player reviews",
    reviewsNote: "Five-star reviews on Google Play, quoted as written.",
    links: "Links",
    stack: "Tech stack",
    team: "Team project",
    solo: "Solo project",
    footer: "Built by hand with HTML, CSS and a little JavaScript.",
    notFound: "That page doesn't exist.",
    codeTitle: "Code sample",
    codeShown: (a, b) => `first ${a} of ${b} lines`,
    codeRange: (r, n) => `lines ${r} of ${n}`,
    codeMore: "Full script available on request.",
    highlights: "Highlights",
    linkKinds: { play: "Google Play", itch: "itch.io", roblox: "Play on Roblox", video: "Watch video", trailer: "Trailer", github: "GitHub", live: "Open live site", spotify: "Listen on Spotify", web: "Website" },
  },
  pl: {
    htmlLang: "pl",
    title: "Albert Cynarzewski | Twórca gier Unity i Roblox",
    description:
      "Twórca gier Unity i Roblox z Bydgoszczy. 4 gry mobilne w Google Play i gra na Robloxie z ok. 100 mln wizyt. Otwarty na role Unity, game developer i mobile.",
    nav: { games: "Gry", featured: "W mediach", about: "O mnie", contact: "Kontakt" },
    langSwitch: "EN",
    langSwitchLabel: "English version",
    role: "Twórca gier Unity i Roblox",
    pitch:
      "Tworzę gry od pierwszej linijki kodu po stronę w sklepie. 4 gry mobilne w Google Play i gra na Robloxie z ok. 100 mln wizyt.",
    seeGames: "Zobacz moje gry",
    downloadCv: "Pobierz CV",
    contact: "Kontakt",
    location: "Bydgoszcz. Również praca zdalna.",
    heroCaption: "Every Second You Get Older, gra na Robloxie, którą prowadziłem: twój awatar starzeje się co sekundę.",
    heroAlt: "Ten sam awatar z Robloxa w wieku 2 i 99 lat oraz ukryta ostatnia forma oznaczona znakami zapytania.",
    stats: [
      { value: "~100 mln", label: "wizyt w grze na Robloxie, którą prowadziłem" },
      { value: "4", label: "gry wydane w Google Play" },
      { value: "~100", label: "gier na Robloxie od 2018 roku" },
      { value: "13,7 mln", label: "subskrypcji ma największy kanał, który grał w moją grę" },
    ],
    featuredTitle: "Wybrane gry",
    featuredLead: "Najlepsze na początku, każda z filmem, moją rolą i liczbami.",
    moreTitle: "Inne projekty",
    moreLead: "Mniejsze gry, narzędzia i projekty poboczne.",
    pressTitle: "W mediach",
    pressLead: "Duzi twórcy grali w moje gry na swoich kanałach.",
    aboutTitle: "O mnie",
    skillsTitle: "Umiejętności",
    certsTitle: "Certyfikaty i kursy",
    contactTitle: "Kontakt",
    contactLead: "Szukam pracy jako Unity / game developer / mobile, w Bydgoszczy lub zdalnie. Najszybciej przez e-mail.",
    copy: "Kopiuj",
    copied: "Skopiowano",
    email: "E-mail",
    playVideo: "Odtwórz wideo",
    viewProject: "Zobacz projekt",
    views: "wyświetleń",
    playing: "w grze",
    hudAge: "Twój wiek",
    watch: "Obejrzyj",
    subs: "subskrypcji",
    backHome: "Wszystkie projekty",
    myRole: "Moja rola",
    challenge: "Wyzwanie",
    built: "Co zbudowałem",
    result: "Wynik",
    screenshots: "Zrzuty ekranu",
    reviewsTitle: "Recenzje graczy",
    reviewsNote: "Recenzje na 5 gwiazdek w Google Play, cytowane w oryginale.",
    links: "Linki",
    stack: "Technologie",
    team: "Projekt zespołowy",
    solo: "Projekt solo",
    footer: "Zbudowane ręcznie w HTML, CSS i odrobinie JavaScriptu.",
    notFound: "Ta strona nie istnieje.",
    codeTitle: "Fragment kodu",
    codeShown: (a, b) => `pierwsze ${a} z ${b} linii`,
    codeRange: (r, n) => `linie ${r} z ${n}`,
    codeMore: "Pełny skrypt udostępnię na prośbę.",
    highlights: "Wyróżnione",
    linkKinds: { play: "Google Play", itch: "itch.io", roblox: "Zagraj na Robloxie", video: "Obejrzyj wideo", trailer: "Zwiastun", github: "GitHub", live: "Otwórz stronę", spotify: "Posłuchaj na Spotify", web: "Strona" },
  },
};

// Featured projects, best first. Each gets its own page.
export const projects = [
  {
    slug: "every-second-you-get-older",
    title: "Every Second You Get Older",
    platforms: ["Roblox", "Roblox Studio", "Luau"],
    dates: "2023–2025",
    team: true,
    video: "3F3zbz0u2dE",
    cover: "/assets/img/every-second-you-get-older/shot-5.webp",
    stat: { en: "~100M visits", pl: "~100 mln wizyt" },
    links: [{ kind: "video", url: "https://youtu.be/3F3zbz0u2dE" }],
    stack: ["Roblox Studio", "Luau", "DataStores", "ModuleScripts", "Gamepasses", "Developer Products", "A/B testing", "Discord"],
    gallery: [
      { src: "/assets/img/every-second-you-get-older/shot-1.webp", w: 1280, h: 720, alt: { en: "The same avatar at age 2, age 99, and a hidden final form marked with question marks.", pl: "Ten sam awatar w wieku 2 i 99 lat oraz ukryta ostatnia forma oznaczona znakami zapytania." } },
      { src: "/assets/img/every-second-you-get-older/shot-2.webp", w: 1280, h: 720, alt: { en: "The age-2 avatar on a playground swing, holding a teddy bear.", pl: "Dwuletni awatar na huśtawce na placu zabaw, z pluszowym misiem." } },
      { src: "/assets/img/every-second-you-get-older/shot-3.webp", w: 1280, h: 720, alt: { en: "A young avatar with a propeller cap looks along a narrow beam towards a golden trophy.", pl: "Młody awatar w czapce z śmigłem patrzy po wąskiej belce w stronę złotego trofeum." } },
      { src: "/assets/img/every-second-you-get-older/shot-4.webp", w: 1280, h: 720, alt: { en: "The age-99 avatar with a cane and long beard in front of a fountain, next to the obby and spinner levels.", pl: "99-letni awatar z laską i długą brodą przed fontanną, obok poziomów obby i spinner." } },
      { src: "/assets/img/every-second-you-get-older/shot-5.webp", w: 1280, h: 720, alt: { en: "The old avatar gets knocked by a red spinning bar.", pl: "Stary awatar dostaje czerwoną obracającą się belką." } },
    ],
    codeParts: [[187, 241], [334, 372]],
    codeNote: {
      en: "Two parts of the save system. Loading: the server opens the save with UpdateAsync and a session lock, waits if the player just hopped from a server that is still saving, retries on errors, and kicks with a clear message rather than ever starting a player on empty data. Saving: every save gets a number, so a slow retry can never overwrite newer progress, and the lock is released when the player leaves.",
      pl: "Dwie części systemu zapisu. Wczytywanie: serwer otwiera zapis przez UpdateAsync z blokadą sesji, czeka, jeśli gracz właśnie przeszedł z serwera, który jeszcze zapisuje, ponawia przy błędach i wyrzuca z jasnym komunikatem, zamiast kiedykolwiek wpuścić gracza na pustych danych. Zapisywanie: każdy zapis ma numer, więc spóźniona próba nigdy nie nadpisze nowszego postępu, a blokada jest zwalniana, gdy gracz wychodzi.",
    },
    highlights: [],
    en: {
      pitch: "A Roblox game where your avatar gets older every second. Challenges, wins and rebirths.",
      role:
        "Founder and Lead Developer. I wrote most of the game's scripts myself, and built the team around it: recruited and paid the scripters, builders, testers and a community manager, set the direction, and ran the game economy and the community.",
      challenge:
        "Turn a one-line idea (your character ages every second) into a game people come back to every day, and make it pay for a team.",
      built: [
        "Core loop: age goes up every second, challenges and wins push you further, rebirths reset you with a bonus, across four maps (Grassland, Moon, Arctic and Island), each with its own stages to unlock.",
        "Game economy: gamepasses and developer products, priced and adjusted from player data.",
        "Live-game systems, about 85% scripted by me (the rest are edited public modules or work from our scripters): anti-cheat, an admin panel and stat editor, data rollback, daily and playtime rewards, luck crates, codes, trophies and badges, a global leaderboard, a custom player list, an effects shop, and soft shutdowns so updates don't kick everyone out.",
        "A/B tests on thumbnails, icons and pricing to raise click-through and conversion.",
        "Team lead: hired, briefed and paid scripters, builders and testers, and reviewed their work.",
        "Community: ran moderation and the Discord server.",
        "A save system built for server hopping: session locks so two servers never write the same save, numbered saves so a late retry can't overwrite newer progress, autosave, and a wait for every save on shutdown.",
      ],
      result: [
        { value: "~100M", label: "visits" },
        { value: "1000s", label: "of daily players" },
        { value: "4M+", label: "views on the Tyler & Snowi video (6.57M subscribers)" },
      ],
    },
    pl: {
      pitch: "Gra na Robloxie, w której twój awatar starzeje się co sekundę. Wyzwania, wygrane i rebirthy.",
      role:
        "Założyciel i Lead Developer. Większość skryptów gry napisałem sam, a wokół niej zbudowałem zespół: rekrutowałem i opłacałem skrypterów, builderów, testerów i managera społeczności, wyznaczałem kierunek, prowadziłem ekonomię gry i społeczność.",
      challenge:
        "Zamienić pomysł w jednym zdaniu (postać starzeje się co sekundę) w grę, do której ludzie wracają codziennie i która utrzyma zespół.",
      built: [
        "Główna pętla: wiek rośnie co sekundę, wyzwania i wygrane pchają cię dalej, rebirth resetuje postęp z bonusem, na czterech mapach (Grassland, Moon, Arctic i Island), każda z własnymi etapami do odblokowania.",
        "Ekonomia gry: gamepassy i developer products, wyceniane i poprawiane na podstawie danych graczy.",
        "Systemy działającej gry, w około 85% napisane przeze mnie (reszta to przerobione publiczne moduły lub praca naszych skrypterów): anty-cheat, panel admina i edytor statystyk, przywracanie danych, nagrody dzienne i za czas gry, skrzynki z szansą, kody, trofea i odznaki, globalny ranking, własna lista graczy, sklep z efektami oraz miękkie wyłączanie serwerów, żeby aktualizacje nie wyrzucały wszystkich z gry.",
        "Testy A/B miniaturek, ikon i cen, żeby zwiększyć klikalność i konwersję.",
        "Prowadzenie zespołu: zatrudniałem, briefowałem i opłacałem skrypterów, builderów i testerów oraz sprawdzałem ich pracę.",
        "Społeczność: moderacja i serwer Discord.",
        "System zapisu odporny na zmiany serwera: blokady sesji, żeby dwa serwery nigdy nie zapisywały tego samego, numerowane zapisy, żeby spóźniona próba nie nadpisała nowszego postępu, autozapis i czekanie na każdy zapis przy zamykaniu serwera.",
      ],
      result: [
        { value: "~100 mln", label: "wizyt" },
        { value: "tysiące", label: "graczy dziennie" },
        { value: "4 mln+", label: "wyświetleń filmu Tyler & Snowi (6,57 mln subskrypcji)" },
      ],
    },
  },
  {
    slug: "talking-pigeon",
    title: "Talking Pigeon",
    platforms: ["Android", "Unity", "C#"],
    dates: null,
    team: false,
    video: "WGCVa7-mqgg",
    cover: "/assets/img/talking-pigeon/cover.webp",
    stat: { en: "6.5K+ downloads on Google Play", pl: "6,5 tys.+ pobrań w Google Play" },
    links: [
      { kind: "play", url: "https://play.google.com/store/apps/details?id=com.piegeon.talkingpigeon" },
      { kind: "itch", url: "https://piegeon-studios.itch.io/talking-pigeon" },
      { kind: "trailer", url: "https://youtube.com/shorts/WGCVa7-mqgg" },
    ],
    stack: ["Unity", "C#", "Blender", "Voice recording", "Voice effects", "Google Play Console"],
    gallery: [
      { src: "/assets/img/talking-pigeon/shot-1.webp", w: 500, h: 1000, alt: { en: "Plays sounds: the pigeon on a brick ledge, with microphone, sound and question buttons.", pl: "Odtwarza dźwięki: gołąb na ceglanym murku, z przyciskami mikrofonu, dźwięku i pytań." } },
      { src: "/assets/img/talking-pigeon/shot-2.webp", w: 500, h: 1000, alt: { en: "Answers questions: the pigeon replies with its beak open.", pl: "Odpowiada na pytania: gołąb odpowiada z otwartym dziobem." } },
      { src: "/assets/img/talking-pigeon/shot-3.webp", w: 500, h: 1000, alt: { en: "Repeats you: the pigeon plays back what you said.", pl: "Powtarza: gołąb odtwarza to, co powiedziałeś." } },
      { src: "/assets/img/talking-pigeon/shot-4.webp", w: 500, h: 1000, alt: { en: "Tap the pigeon's belly to make it react.", pl: "Dotknij brzucha gołębia, żeby zareagował." } },
      { src: "/assets/img/talking-pigeon/shot-5.webp", w: 500, h: 1000, alt: { en: "Tap its neck and the pigeon squawks with its head tilted back.", pl: "Dotknij szyi, a gołąb zaskrzeczy z odchyloną głową." } },
    ],
    reviews: [
      "Pigeon told me that the capital of france was russia, best game ever",
      "I loved it, super funny!",
      "This is a fantastic app, it changed my life!",
    ],
    highlights: [],
    codeParts: [[385, 476]],
    codeNote: {
      en: "From the pigeon's main script: it listens to the microphone, first measures the room's background noise, and only counts sound as speech once it stays above that level for about 50 ms, so a click or a bump doesn't set it off. 1.2 seconds of quiet ends the recording.",
      pl: "Z głównego skryptu gołębia: słucha mikrofonu, najpierw mierzy szum tła w pokoju, a dźwięk uznaje za mowę dopiero, gdy przez około 50 ms jest głośniejszy od tego poziomu, więc kliknięcie czy stuknięcie go nie uruchomi. 1,2 sekundy ciszy kończy nagranie.",
    },
    en: {
      pitch: "A talking pigeon for Android that repeats what you say. My most downloaded app.",
      role: "Solo developer: design, code, audio, publishing and the trailer. The 3D pigeon started as free models that I edited in Blender.",
      challenge:
        "Turn a simple idea, a pigeon that talks back, into an app people keep coming back to.",
      built: [
        "Records your voice and plays it back as the pigeon, with voice effects.",
        "A sound button and a question mode where the pigeon answers you.",
        "Tap reactions: poke the pigeon's belly or neck and it responds.",
        "Store listing, screenshots and a vertical trailer for YouTube Shorts.",
      ],
      result: [
        { value: "6.5K+", label: "downloads on Google Play" },
        { value: "1.8K", label: "monthly active users" },
        { value: "7", label: "five-star reviews" },
      ],
    },
    pl: {
      pitch: "Gadający gołąb na Androida, który powtarza, co mówisz. Moja najczęściej pobierana aplikacja.",
      role: "Twórca solo: projekt, kod, dźwięk, publikacja i zwiastun. Gołąb 3D powstał z darmowych modeli, które przerobiłem w Blenderze.",
      challenge:
        "Zamienić prosty pomysł, gołębia, który odpowiada, w aplikację, do której ludzie wracają.",
      built: [
        "Nagrywa twój głos i odtwarza go jako gołąb, z efektami głosu.",
        "Przycisk dźwięków i tryb pytań, w którym gołąb ci odpowiada.",
        "Reakcje na dotyk: szturchnij gołębia w brzuch albo szyję, a zareaguje.",
        "Strona w sklepie, zrzuty ekranu i pionowy zwiastun na YouTube Shorts.",
      ],
      result: [
        { value: "6,5 tys.+", label: "pobrań w Google Play" },
        { value: "1,8 tys.", label: "aktywnych użytkowników miesięcznie" },
        { value: "7", label: "recenzji na 5 gwiazdek" },
      ],
    },
  },
  {
    slug: "shiba-no-tsuri",
    title: "Shiba no Tsuri",
    platforms: ["Android", "Unity", "C#"],
    dates: "2026",
    team: false,
    video: "xYDdobe303Y",
    cover: "/assets/img/shiba-no-tsuri/cover.webp",
    stat: { en: "Live on Google Play", pl: "Dostępna w Google Play" },
    links: [
      { kind: "play", url: "https://play.google.com/store/apps/details?id=com.piegeon.shibanotsuri" },
      { kind: "itch", url: "https://piegeon-studios.itch.io/shiba-no-tsuri" },
      { kind: "trailer", url: "https://youtu.be/xYDdobe303Y" },
    ],
    stack: ["Unity", "C#", "Unity IAP", "Play Games Services", "Ad mediation", "Google Play Console"],
    gallery: [
      { src: "/assets/img/shiba-no-tsuri/shot-1.webp", w: 1280, h: 720, alt: { en: "The Shiba sits on a wooden pier under a cherry tree, fishing rod in paw.", pl: "Shiba siedzi na drewnianym pomoście pod wiśnią, z wędką w łapach." } },
      { src: "/assets/img/shiba-no-tsuri/shot-2.webp", w: 1280, h: 720, alt: { en: "Underwater view: the red bobber on the line, with fish swimming past.", pl: "Widok pod wodą: czerwony spławik na żyłce i przepływające ryby." } },
      { src: "/assets/img/shiba-no-tsuri/shot-3.webp", w: 1280, h: 720, alt: { en: "Deep water: a glowing lure lights up the fish around it.", pl: "Głęboka woda: świecąca przynęta oświetla ryby wokół." } },
      { src: "/assets/img/shiba-no-tsuri/shot-4.webp", w: 1280, h: 720, alt: { en: "A school of fish near the lake bed, by the fishing line.", pl: "Ławica ryb przy dnie jeziora, obok żyłki." } },
    ],
    highlights: [],
    codeParts: [[5, 21], [220, 279]],
    codeNote: {
      en: "The reeling fight: holding while the fish pulls builds strain on the line, reeling while it rests is the safe move, and some fish spin or make long runs. Full strain snaps the line. The Steady Line purchase only slows the build-up.",
      pl: "Walka przy zwijaniu: trzymanie, gdy ryba ciągnie, napina żyłkę, zwijanie, gdy odpoczywa, jest bezpieczne, a niektóre ryby się kręcą albo robią długie odjazdy. Pełne napięcie zrywa żyłkę. Zakup Steady Line tylko spowalnia narastanie napięcia.",
    },
    en: {
      pitch: "A Japanese-themed fishing game starring a Shiba Inu, in minimalist flat vector art.",
      role: "Everything, solo: design, code, art, audio, monetization, publishing and the trailer.",
      challenge:
        "Ship a complete, polished mobile game alone, with real monetization and cloud saves, and get it through Google Play review.",
      built: [
        "Fishing gameplay and progression in Unity and C#.",
        "In-app purchases with Unity IAP.",
        "Cloud save through Google Play Games Services, so progress follows the player across devices.",
        "Ad mediation set up to balance revenue against player experience.",
        "Flat vector art style, store listing and trailer.",
      ],
      result: [
        { value: "Live", label: "on Google Play" },
        { value: "1 person", label: "built all of it" },
      ],
    },
    pl: {
      pitch: "Gra wędkarska w japońskim klimacie z Shiba Inu w roli głównej, w minimalistycznej płaskiej grafice wektorowej.",
      role: "Wszystko, solo: projekt, kod, grafika, dźwięk, monetyzacja, publikacja i zwiastun.",
      challenge:
        "Samodzielnie wydać kompletną, dopracowaną grę mobilną z prawdziwą monetyzacją i zapisem w chmurze i przejść weryfikację Google Play.",
      built: [
        "Mechanika łowienia i progresja w Unity i C#.",
        "Zakupy w aplikacji przez Unity IAP.",
        "Zapis w chmurze przez Google Play Games Services, więc postęp działa na każdym urządzeniu.",
        "Mediacja reklam ustawiona tak, żeby pogodzić przychód z wygodą gracza.",
        "Płaski styl wektorowy, strona w sklepie i zwiastun.",
      ],
      result: [
        { value: "Dostępna", label: "w Google Play" },
        { value: "1 osoba", label: "zrobiła całość" },
      ],
    },
  },
  {
    slug: "cats-vs-dogs",
    title: "Cats vs Dogs",
    platforms: ["Android", "Unity", "C#"],
    dates: "2026",
    team: false,
    video: "Ndy008SgRhU",
    cover: "/assets/img/cats-vs-dogs/cover.webp",
    stat: { en: "Live on Google Play", pl: "Dostępna w Google Play" },
    links: [
      { kind: "play", url: "https://play.google.com/store/apps/details?id=com.piegeon.catsvsdogs" },
      { kind: "itch", url: "https://piegeon-studios.itch.io/cats-vs-dogs" },
      { kind: "trailer", url: "https://youtu.be/Ndy008SgRhU" },
    ],
    stack: ["Unity", "C#", "2D physics", "AdMob", "LevelPlay", "Premiere Pro"],
    gallery: [
      { src: "/assets/img/cats-vs-dogs/shot-1.webp", w: 1280, h: 575, alt: { en: "A cat flies along the dotted aim line towards a glass fort full of dogs.", pl: "Kot leci po kropkowanym torze w stronę szklanej fortecy pełnej psów." } },
      { src: "/assets/img/cats-vs-dogs/shot-2.webp", w: 1280, h: 575, alt: { en: "Wooden shelters collapse as boulders roll down onto the dogs.", pl: "Drewniane osłony się walą, a głazy staczają się na psy." } },
      { src: "/assets/img/cats-vs-dogs/shot-3.webp", w: 1280, h: 575, alt: { en: "A striped cat swings on a vine to reach dogs hanging from the ceiling.", pl: "Pręgowany kot huśta się na lianie, żeby dosięgnąć psów zwisających z sufitu." } },
      { src: "/assets/img/cats-vs-dogs/shot-4.webp", w: 1280, h: 575, alt: { en: "The red cat lines up a shot at a stone tower with TNT.", pl: "Czerwony kot celuje w kamienną wieżę z TNT." } },
      { src: "/assets/img/cats-vs-dogs/shot-5.webp", w: 1280, h: 575, alt: { en: "Dogs float on red balloons above glass blocks.", pl: "Psy unoszą się na czerwonych balonach nad szklanymi blokami." } },
    ],
    highlights: [],
    codeParts: [[222, 257], [418, 467]],
    codeNote: {
      en: "From the slingshot script: the aim assist dots use the same launch speed and gravity as the real shot, so they show where the cat will actually fly. Below that, the next cats in line find a path over walls on their way to the slingshot.",
      pl: "Ze skryptu procy: kropki celowania liczą tor z tą samą prędkością i grawitacją co prawdziwy strzał, więc pokazują, gdzie kot naprawdę poleci. Niżej kolejne koty w kolejce szukają drogi przez ściany w drodze do procy.",
    },
    en: {
      pitch: "A 2D slingshot physics game: cats against dogs.",
      role: "Everything, solo: design, code, art, monetization, publishing, the trailer and a parody ad.",
      challenge:
        "Make slingshot physics feel satisfying on a phone screen, and market a small game with no budget.",
      built: [
        "2D slingshot aiming and physics in Unity.",
        "Ad mediation with AdMob and LevelPlay.",
        "Official trailer, plus “Doctor Pigeon recommends”, a 1950s-style parody ad I filmed and edited.",
      ],
      result: [
        { value: "Live", label: "on Google Play" },
        { value: "1.7K", label: "views on the official trailer" },
      ],
    },
    pl: {
      pitch: "Fizyczna gra 2D z procą: koty kontra psy.",
      role: "Wszystko, solo: projekt, kod, grafika, monetyzacja, publikacja, zwiastun i reklama-parodia.",
      challenge:
        "Sprawić, żeby strzelanie z procy dawało frajdę na ekranie telefonu, i wypromować małą grę bez budżetu.",
      built: [
        "Celowanie z procy i fizyka 2D w Unity.",
        "Mediacja reklam przez AdMob i LevelPlay.",
        "Oficjalny zwiastun oraz „Doktor Gołąb poleca”, parodia reklamy w stylu lat 50., którą nagrałem i zmontowałem.",
      ],
      result: [
        { value: "Dostępna", label: "w Google Play" },
        { value: "1,7 tys.", label: "wyświetleń oficjalnego zwiastuna" },
      ],
    },
  },
  {
    slug: "searious-battles",
    title: "Searious Battles",
    platforms: ["Android", "Unity", "C#"],
    dates: "2026",
    team: false,
    video: "VQK06FAy5Qk",
    cover: "/assets/img/searious-battles/shot-2.webp",
    stat: { en: "Live on Google Play · 15 enemy crews", pl: "Dostępna w Google Play · 15 wrogich załóg" },
    links: [
      { kind: "play", url: "https://play.google.com/store/apps/details?id=com.piegeon.seariousbattles" },
      { kind: "itch", url: "https://piegeon-studios.itch.io/searious-battles" },
      { kind: "trailer", url: "https://youtu.be/VQK06FAy5Qk" },
    ],
    stack: ["Unity", "C#", "Unity IAP", "Play Games Services", "AdMob", "Google Play Console"],
    gallery: [
      { src: "/assets/img/searious-battles/shot-1.webp", w: 1280, h: 720, alt: { en: "Level 1: a snorkelling hero on a raft aims a water gun at 20 degrees and 63% power, with a shark nearby.", pl: "Poziom 1: bohater z fajką na tratwie celuje z pistoletu na wodę pod kątem 20 stopni z siłą 63%, obok rekin." } },
      { src: "/assets/img/searious-battles/shot-2.webp", w: 1280, h: 720, alt: { en: "Level 10, The Big Bosses: crowned enemies on boats and a stone tower, with a headshot.", pl: "Poziom 10, The Big Bosses: wrogowie w koronach na łodziach i kamiennej wieży, trafienie w głowę." } },
      { src: "/assets/img/searious-battles/shot-3.webp", w: 1280, h: 720, alt: { en: "Level 4, Pebble Pirates: pirates on a sand island and a sailboat, with a shot in mid-air.", pl: "Poziom 4, Pebble Pirates: piraci na piaszczystej wyspie i żaglówce, pocisk w locie." } },
      { src: "/assets/img/searious-battles/shot-4.webp", w: 1280, h: 720, alt: { en: "An upgraded raft with crates and three crew members, aiming into a strong wind.", pl: "Ulepszona tratwa ze skrzyniami i trzema członkami załogi, celowanie pod silny wiatr." } },
    ],
    highlights: [],
    codeParts: [[19, 21], [34, 63]],
    codeNote: {
      en: "How enemies aim: they lob over towers and rocks in the way, check the power against a simulated flight with their real weapon and most of the wind, and miss by less each level and with every shot they take. Now and then one throws a wild shot.",
      pl: "Jak celują wrogowie: przerzucają nad wieżami i skałami na drodze, sprawdzają siłę na symulowanym locie z prawdziwą bronią i większością wiatru, a z każdym poziomem i każdym strzałem pudłują mniej. Co jakiś czas któryś rzuca na oślep.",
    },
    en: {
      pitch: "A turn-based artillery game for Android: set the angle and power, allow for the wind, and knock enemy crews off their boats.",
      role: "Everything, solo: design, code, art, monetization and publishing.",
      challenge:
        "Make enemies that feel fair: beatable on the first levels, sharper later, and never perfect.",
      built: [
        "15 levels, each against its own crew with its own weapon: bottles, axes, snowballs, rockets and more, up to boss fights.",
        "Enemy AI that picks an angle, lobs over obstacles and gets more accurate level by level and shot by shot.",
        "Wind, destructible blocks and towers, and raft upgrades between levels.",
        "A duel mode, crew against crew, on 6 maps.",
        "The game logic is plain C# with no Unity code in it, so I can test whole battles without opening the editor.",
        "In-app purchases, cloud save through Google Play Games Services, and AdMob ads.",
      ],
      result: [
        { value: "Live", label: "on Google Play" },
        { value: "15", label: "levels and enemy crews" },
      ],
    },
    pl: {
      pitch: "Turowa gra artyleryjska na Androida: ustaw kąt i siłę, uwzględnij wiatr i strąć wrogie załogi z ich łodzi.",
      role: "Wszystko, solo: projekt, kod, grafika, monetyzacja i publikacja.",
      challenge:
        "Zrobić wrogów, którzy grają uczciwie: do pokonania na pierwszych poziomach, celniejsi później i nigdy idealni.",
      built: [
        "15 poziomów, każdy z własną załogą i własną bronią: butelki, topory, śnieżki, rakiety i więcej, aż po walki z bossami.",
        "AI wrogów, które wybiera kąt, przerzuca nad przeszkodami i z poziomu na poziom oraz ze strzału na strzał trafia coraz celniej.",
        "Wiatr, niszczalne bloki i wieże oraz ulepszanie tratwy między poziomami.",
        "Tryb pojedynku, załoga na załogę, na 6 mapach.",
        "Logika gry to czysty C# bez kodu Unity, więc mogę testować całe bitwy bez otwierania edytora.",
        "Zakupy w aplikacji, zapis w chmurze przez Google Play Games Services i reklamy AdMob.",
      ],
      result: [
        { value: "Dostępna", label: "w Google Play" },
        { value: "15", label: "poziomów i wrogich załóg" },
      ],
    },
  },
  {
    slug: "long-neck-testing",
    title: "Long Neck Testing",
    platforms: ["Roblox", "Roblox Studio", "Luau"],
    dates: null,
    team: false,
    video: "Z9E9MepRah8",
    cover: null,
    stat: { en: "Played by H2ODelirious", pl: "Grał w nią H2ODelirious" },
    links: [{ kind: "video", url: "https://youtu.be/Z9E9MepRah8" }],
    stack: ["Roblox Studio", "Luau"],
    gallery: [
      { src: "/assets/img/long-neck-testing/shot-1.webp", w: 768, h: 432, alt: { en: "A classic Roblox avatar with a long yellow neck curving up from its body, with other long necks around it.", pl: "Klasyczny awatar z Robloxa z długą żółtą szyją wygiętą w górę, a wokół inne długie szyje." } },
      { src: "/assets/img/long-neck-testing/shot-2.webp", w: 512, h: 512, alt: { en: "A sad long-necked avatar covered in oil stains, standing in the desert.", pl: "Smutny awatar z długą szyją, poplamiony olejem, na pustyni." } },
    ],
    highlights: [],
    en: {
      pitch: "A solo Roblox game where you explore the map and collect badges. Played on a 13.7M-subscriber channel.",
      role: "Solo developer: idea, building and scripting.",
      challenge:
        "Make a small map worth exploring, with enough badges to find that players keep looking around.",
      built: [
        "A map to explore, with badges hidden around it to find and collect.",
        "The original game files were lost, so the video and two screenshots below are what is left of it.",
      ],
      result: [
        { value: "855K+", label: "views on H2ODelirious’ video" },
        { value: "13.7M", label: "subscribers on that channel" },
      ],
    },
    pl: {
      pitch: "Solowa gra na Robloxie, w której zwiedzasz mapę i zbierasz odznaki. Pokazana na kanale z 13,7 mln subskrypcji.",
      role: "Twórca solo: pomysł, budowa i skrypty.",
      challenge:
        "Zrobić małą mapę, którą warto zwiedzać, z odznakami, dla których gracze szukają dalej.",
      built: [
        "Mapa do zwiedzania z odznakami ukrytymi w różnych miejscach.",
        "Oryginalne pliki gry przepadły, więc film i dwa zrzuty ekranu poniżej to wszystko, co z niej zostało.",
      ],
      result: [
        { value: "855 tys.+", label: "wyświetleń filmu H2ODelirious" },
        { value: "13,7 mln", label: "subskrypcji tego kanału" },
      ],
    },
  },
  {
    slug: "climb-stairs-for-admin",
    title: "Climb Stairs For Admin",
    platforms: ["Roblox", "Roblox Studio", "Luau"],
    dates: null,
    team: false,
    video: "MWx6sRovfl0",
    cover: "/assets/img/climb-stairs-for-admin/cover.webp",
    stat: { en: "135 admin commands", pl: "135 komend admina" },
    links: [{ kind: "video", url: "https://youtu.be/MWx6sRovfl0" }],
    stack: ["Roblox Studio", "Luau", "ModuleScripts", "RemoteEvents", "DataStores", "TextService"],
    gallery: [
      { src: "/assets/img/climb-stairs-for-admin/shot-1.webp", w: 1280, h: 720, alt: { en: "The top of the climb: a purple platform in space, with Earth and the Moon behind.", pl: "Szczyt wspinaczki: fioletowa platforma w kosmosie, za nią Ziemia i Księżyc." } },
      { src: "/assets/img/climb-stairs-for-admin/shot-2.webp", w: 1280, h: 720, alt: { en: "Climbing a long snowy staircase between mountain peaks.", pl: "Wspinaczka po długich zaśnieżonych schodach między szczytami." } },
      { src: "/assets/img/climb-stairs-for-admin/shot-3.webp", w: 563, h: 563, alt: { en: "The game icon: an avatar looking up the stairs at a glowing ADMIN sign.", pl: "Ikona gry: awatar patrzy w górę schodów na świecący napis ADMIN." } },
    ],
    codeParts: [[1, 33], [50, 55]],
    highlights: [],
    codeNote: {
      en: "From the ModuleScript: every command is looked up by name or alias, checked against the player's rank, and run inside pcall so one broken command can't take the admin system down.",
      pl: "Z ModuleScriptu: każda komenda jest szukana po nazwie lub aliasie, sprawdzana względem rangi gracza i uruchamiana w pcall, więc jedna zepsuta komenda nie wyłączy całego systemu admina.",
    },
    en: {
      pitch: "A Roblox climbing game I made for our group: reach the top to get admin, powered by my own admin system.",
      role: "Solo developer: the game and the whole admin system behind it.",
      challenge:
        "Give players a big set of fun admin powers while making sure nobody can go past their rank or break the server.",
      built: [
        "A custom admin system in three parts: a LocalScript for the player's side and UI, a server Script that receives commands, and a ModuleScript that holds all the command logic.",
        "135 commands, from fly, noclip and morphs to jail, server lock, bans and data rollback, plus aliases for the common ones.",
        "Ranks with permission levels: each command has a minimum level, and lower ranks can't target other players or use all and others.",
        "Partial name matching, so a few letters of a player's name are enough, and targets like me, all, others and random.",
        "A notification queue, so messages slide in one at a time instead of piling up, and Roblox's text filter on everything players can type.",
      ],
      result: [
        { value: "135", label: "admin commands" },
        { value: "3", label: "script types working together" },
      ],
    },
    pl: {
      pitch: "Gra wspinaczkowa na Robloxie, którą zrobiłem dla naszej grupy: dojdź na szczyt, żeby dostać admina, działającego na moim własnym systemie.",
      role: "Twórca solo: gra i cały system admina.",
      challenge:
        "Dać graczom dużo zabawnych mocy admina, a przy tym dopilnować, żeby nikt nie wyszedł poza swoją rangę ani nie popsuł serwera.",
      built: [
        "Własny system admina z trzech części: LocalScript po stronie gracza i interfejsu, Script na serwerze, który odbiera komendy, i ModuleScript z całą logiką komend.",
        "135 komend, od latania, noclipa i morphów po więzienie, blokadę serwera, bany i przywracanie danych, plus aliasy dla najczęstszych.",
        "Rangi z poziomami uprawnień: każda komenda ma minimalny poziom, a niższe rangi nie mogą celować w innych graczy ani używać all i others.",
        "Dopasowanie po fragmencie nazwy, więc wystarczy kilka liter nicku, oraz cele typu me, all, others i random.",
        "Kolejka powiadomień, żeby wiadomości wjeżdżały po jednej, a nie nakładały się, i filtr tekstu Robloxa na wszystkim, co gracze mogą wpisać.",
      ],
      result: [
        { value: "135", label: "komend admina" },
        { value: "3", label: "typy skryptów współpracujące ze sobą" },
      ],
    },
  },
  {
    slug: "weapon-tycoon",
    title: "Weapon Tycoon",
    platforms: ["Roblox", "Roblox Studio", "Luau"],
    dates: null,
    team: false,
    video: "oWUqV5CUUNE",
    cover: "/assets/img/weapon-tycoon/cover.webp",
    stat: { en: "Built from scratch, no template", pl: "Od zera, bez szablonu" },
    links: [{ kind: "video", url: "https://youtu.be/oWUqV5CUUNE" }],
    stack: ["Roblox Studio", "Luau", "Badges"],
    gallery: [
      { src: "/assets/img/weapon-tycoon/shot-1.webp", w: 768, h: 418, alt: { en: "Inside the factory: weapons and tanks on display and a golden statue to claim.", pl: "Wnętrze fabryki: bronie i czołgi na wystawie oraz złota figura do odebrania." } },
      { src: "/assets/img/weapon-tycoon/shot-2.webp", w: 768, h: 418, alt: { en: "Furnaces lined up behind a conveyor on the factory floor.", pl: "Piece ustawione za taśmociągiem na hali fabryki." } },
    ],
    codeNote: {
      en: "The buy-button script: when the factory's owner steps on a button and can afford it, it takes the cash, builds the item and unlocks the next buttons in the chain.",
      pl: "Skrypt przycisków zakupu: gdy właściciel fabryki stanie na przycisku i ma dość kasy, skrypt pobiera pieniądze, buduje przedmiot i odblokowuje kolejne przyciski.",
    },
    codeParts: [[8, 65]],
    highlights: [],
    en: {
      pitch: "A Roblox tycoon where you build up a weapon factory, grab cash crates and fight bosses. Every script and every build made from zero.",
      role: "Solo developer: all the scripts and every build, made from Roblox parts. The weapons started as public models that I fixed and reworked a lot.",
      challenge:
        "Make a tycoon that doesn't feel like a template, with every system written by me instead of a starter kit.",
      built: [
        "The whole tycoon loop from scratch: claiming a factory, furnaces and conveyors that make money, and buying upgrades.",
        "Cash crates that appear around the map and disappear if nobody grabs them in time.",
        "Boss fights and badges.",
        "Every building made by hand from Roblox parts.",
        "Weapons based on public models, fixed and changed heavily so they work with the game.",
      ],
      result: [
        { value: "100%", label: "of the scripts written from scratch" },
        { value: "0", label: "templates or starter kits" },
      ],
    },
    pl: {
      pitch: "Tycoon na Robloxie, w którym rozbudowujesz fabrykę broni, zbierasz skrzynki z kasą i walczysz z bossami. Każdy skrypt i każda budowla zrobione od zera.",
      role: "Twórca solo: wszystkie skrypty i każda budowla, złożona z części Robloxa. Bronie powstały z publicznych modeli, które naprawiłem i mocno przerobiłem.",
      challenge:
        "Zrobić tycoona, który nie wygląda jak szablon, z każdym systemem napisanym przeze mnie zamiast gotowego zestawu.",
      built: [
        "Cała pętla tycoona od zera: zajmowanie fabryki, piece i taśmociągi, które zarabiają, oraz kupowanie ulepszeń.",
        "Skrzynki z kasą, które pojawiają się na mapie i znikają, jeśli nikt ich nie zbierze na czas.",
        "Walki z bossami i odznaki.",
        "Każdy budynek zrobiony ręcznie z części Robloxa.",
        "Bronie oparte na publicznych modelach, naprawione i mocno zmienione, żeby pasowały do gry.",
      ],
      result: [
        { value: "100%", label: "skryptów napisanych od zera" },
        { value: "0", label: "szablonów i gotowych zestawów" },
      ],
    },
  },
  {
    slug: "infinity-gauntlet-testing",
    title: "Infinity Gauntlet Testing",
    platforms: ["Roblox", "Roblox Studio", "Luau"],
    dates: null,
    team: false,
    video: "ECeNZcA7OUg",
    cover: "/assets/img/infinity-gauntlet-testing/cover.webp",
    stat: { en: "8 gauntlet powers", pl: "8 mocy rękawicy" },
    links: [{ kind: "video", url: "https://youtu.be/ECeNZcA7OUg" }],
    stack: ["Roblox Studio", "Luau", "RemoteEvents", "Game passes"],
    gallery: [
      { src: "/assets/img/infinity-gauntlet-testing/shot-1.webp", w: 768, h: 418, alt: { en: "The snap: a classic Roblox avatar crumbling into dust, one arm already fading away.", pl: "Pstryknięcie: klasyczny awatar z Robloxa rozsypuje się w pył, jedna ręka już znika." } },
      { src: "/assets/img/infinity-gauntlet-testing/shot-2.webp", w: 768, h: 418, alt: { en: "The Infinity Gauntlet on the ground with its stones glowing, next to a pile of dust.", pl: "Rękawica Nieskończoności na ziemi ze świecącymi kamieniami, obok kupka pyłu." } },
    ],
    codeParts: [[22, 89], [144, 169]],
    highlights: [],
    codeNote: {
      en: "The server side of the gauntlet: the client sends the key and what the player is aiming at, and the server checks the cooldown, plays the animation and lights up the right stone. Shown here: the snap, which dissolves the target into dust part by part, and the Power stone's knockback punch.",
      pl: "Serwerowa część rękawicy: klient wysyła klawisz i to, w co gracz celuje, a serwer sprawdza odnowienie, odpala animację i podświetla właściwy kamień. Tu widać pstryknięcie, które rozsypuje cel w pył część po części, oraz cios Kamienia Mocy z odrzutem.",
    },
    en: {
      pitch: "A Roblox fan game where you wield the Infinity Gauntlet against NPCs or other players, with PvP you can turn on and off.",
      role: "Solo developer: I rebuilt the game from scratch with a fully custom gauntlet instead of cloned tools.",
      challenge:
        "Give every stone its own power and a clear visual effect, all played from the keyboard.",
      built: [
        "The snap: the target fades into dust part by part, with ash particles.",
        "A stone on each key: Time turns the target into a skeleton, Reality turns them into a random object, Power is a heavy knockback punch, Space drops a meteor where you aim, and Soul fires an energy ball.",
        "Each stone lights up on the gauntlet in its own colour, with its own animation and sound.",
        "Game passes for stopping time and turning into Thanos, with a purchase prompt for players who don't own them yet.",
        "PvP is opt-in: the stones only hit players who have it turned on.",
      ],
      result: [
        { value: "8", label: "powers, each on its own key" },
        { value: "2", label: "game passes" },
      ],
    },
    pl: {
      pitch: "Fanowska gra na Robloxie, w której używasz Rękawicy Nieskończoności przeciw NPC lub innym graczom, z PvP do włączania i wyłączania.",
      role: "Twórca solo: przebudowałem grę od zera z w pełni własną rękawicą zamiast skopiowanych narzędzi.",
      challenge:
        "Dać każdemu kamieniowi własną moc i wyraźny efekt, a wszystko obsługiwać z klawiatury.",
      built: [
        "Pstryknięcie: cel rozsypuje się w pył część po części, z cząsteczkami popiołu.",
        "Kamień pod każdym klawiszem: Czas zamienia cel w szkielet, Rzeczywistość w losowy przedmiot, Moc to mocny cios z odrzutem, Przestrzeń zrzuca meteoryt tam, gdzie celujesz, a Dusza wystrzeliwuje kulę energii.",
        "Każdy kamień świeci na rękawicy własnym kolorem, z własną animacją i dźwiękiem.",
        "Gamepassy na zatrzymanie czasu i zamianę w Thanosa, z okienkiem zakupu dla graczy, którzy ich jeszcze nie mają.",
        "PvP jest opcjonalne: kamienie trafiają tylko graczy, którzy je włączyli.",
      ],
      result: [
        { value: "8", label: "mocy, każda pod osobnym klawiszem" },
        { value: "2", label: "gamepassy" },
      ],
    },
  },
];

// Smaller cards. No separate pages.
export const more = [
  {
    title: "Grzybomapa",
    tags: ["JavaScript", "Geodata", "APIs"],
    links: [{ kind: "live", url: "https://rodzicdlakonta-arch.github.io/grzybomapa/" }],
    icon: "/assets/img/grzybomapa/icon.svg",
    shotRatio: "2 / 1",
    shots: [
      { src: "/assets/img/grzybomapa/shot-1.webp", alt: { en: "Porcini (Boletus edulis) selected: a heatmap of likely spots over the forests, next to its season, soil pH and habitat card.", pl: "Wybrany borowik szlachetny: mapa prawdopodobnych miejsc nad lasami, obok karta z sezonem, pH gleby i siedliskiem." } },
      { src: "/assets/img/grzybomapa/shot-2.webp", alt: { en: "Orange birch bolete hotspots inside a pine forest, with a tooltip naming the forest type.", pl: "Miejsca koźlarza czerwonego w borze sosnowym, z dymkiem podającym typ lasu." } },
      { src: "/assets/img/grzybomapa/shot-3.webp", alt: { en: "The weather panel: -3°C, rain over the last 7 days and a 12% rating for today, with a frost warning.", pl: "Panel pogody: -3°C, opady z ostatnich 7 dni i ocena 12% na dziś, z ostrzeżeniem o przymrozku." } },
      { src: "/assets/img/grzybomapa/shot-4.webp", alt: { en: "The soil pH layer across northern Poland, from acidic pine forests to alkaline fields.", pl: "Warstwa pH gleby w północnej Polsce, od kwaśnych borów po zasadowe pola." } },
    ],
    en: "A mushroom-finding map of Poland. 119 species, each with a heatmap of likely spots built from forest type, soil pH and terrain data, plus live weather that rates today's conditions. Live beta.",
    pl: "Mapa grzybowa Polski. 119 gatunków, każdy z mapą prawdopodobnych miejsc liczoną z typu lasu, pH gleby i ukształtowania terenu, oraz pogoda na żywo, która ocenia dzisiejsze warunki. Działająca beta.",
  },
  {
    title: { en: "Router control app", pl: "Aplikacja do sterowania routerami" },
    tags: ["Kotlin", "Jetpack Compose", "Reverse engineering", "Claude Code"],
    links: [],
    icon: "/assets/img/router-app/icon.webp",
    shotRatio: "12 / 25",
    shots: [
      { src: "/assets/img/router-app/shot-1.webp", alt: { en: "Home screen: one big button blocks or unblocks the chosen laptop, with both routers' status below.", pl: "Ekran główny: jeden duży przycisk blokuje lub odblokowuje wybrany laptop, a pod nim stan obu routerów." } },
      { src: "/assets/img/router-app/shot-2.webp", alt: { en: "Devices from both routers in one list, with search, online and blocked filters, and a Block button on each.", pl: "Urządzenia z obu routerów na jednej liście, z wyszukiwaniem, filtrami online i zablokowanych oraz przyciskiem Blokuj przy każdym." } },
      { src: "/assets/img/router-app/shot-3.webp", alt: { en: "Settings: both routers, the big-button device, an event log, and a note that passwords stay encrypted on the phone.", pl: "Ustawienia: oba routery, urządzenie pod dużym przyciskiem, dziennik zdarzeń i informacja, że hasła zostają zaszyfrowane w telefonie." } },
    ],
    en: "Blocks or unblocks any device on my two home routers, a TP-Link Deco HX520 and a ZTE MF297D, with one tap. Neither has a public API, so I reverse-engineered both web admin protocols with Claude Code and reimplemented them in Kotlin. Written and compiled entirely on my phone (see below), tested on the real routers and in daily use.",
    pl: "Blokuje i odblokowuje dowolne urządzenie na moich dwóch domowych routerach, TP-Link Deco HX520 i ZTE MF297D, jednym dotknięciem. Żaden nie ma publicznego API, więc razem z Claude Code rozpracowałem protokoły obu paneli administracyjnych i odtworzyłem je w Kotlinie. Napisana i skompilowana w całości na telefonie (niżej), przetestowana na prawdziwych routerach i używana na co dzień.",
    details: {
      en: {
        summary: "How it works",
        groups: [
          { h: "Router protocols", items: [
            ["TP-Link HX520", "every request is encrypted. A random AES key encrypts the body (AES-CBC), and that key plus a session hash are encrypted with the router's RSA-512 public key, unpadded, the same way its own JavaScript does it. Blocking adds a Drop rule to the access-control blacklist. The router allows one admin session at a time, so the app always logs out, and it retries the router's random HTTP 406 errors."],
            ["ZTE MF297D", "challenge-response login, SHA256(SHA256(password) + server nonce). Every write also needs a token made from the firmware version and a second nonce. Blocking adds the MAC address to the Wi-Fi blacklist."],
            ["No locking yourself out", "the app asks each router which MAC address the phone has and refuses to block the phone or the router."],
          ] },
          { h: "App", items: [
            ["Devices", "search, filters, renaming and 30 days of last-online history. A device seen on both routers is linked into one entry."],
            ["Wi-Fi switching", "joins the right network for each router, waits for the router to answer and falls back to the default route if it can't reach it."],
            ["Security", "router passwords are encrypted with the Android Keystore (AES-GCM) and never leave the phone."],
            ["Diagnostics", "an in-app event log and copyable error details. Polish UI with an English translation."],
          ] },
          { h: "Built and tested on the phone", items: [
            ["Build", "Gradle 8.9, AGP 8.5.2, Kotlin 2.0.21 and Compose on ARM64 Linux in Termux. One command builds, signs and copies the APK to Downloads."],
            ["Testing", "the protocols were prototyped in Python against the real routers, then ported to Kotlin. A JVM test logs in to the real router, blocks and unblocks a fake MAC address and checks the self-block guard."],
            ["On real hardware", "blocking and unblocking work on both routers, and automatic Wi-Fi switching works on Android 17."],
          ] },
        ],
      },
      pl: {
        summary: "Jak to działa",
        groups: [
          { h: "Protokoły routerów", items: [
            ["TP-Link HX520", "każde zapytanie jest szyfrowane. Losowy klucz AES szyfruje treść (AES-CBC), a ten klucz razem z hashem sesji jest szyfrowany publicznym kluczem RSA-512 routera, bez paddingu, tak samo jak robi to jego własny JavaScript. Blokowanie dodaje regułę Drop do czarnej listy kontroli dostępu. Router pozwala na jedną sesję admina naraz, więc aplikacja zawsze się wylogowuje i ponawia losowe błędy HTTP 406."],
            ["ZTE MF297D", "logowanie typu challenge-response, SHA256(SHA256(hasło) + nonce serwera). Każdy zapis wymaga też tokenu z wersji firmware'u i drugiego nonce'a. Blokowanie dodaje adres MAC do czarnej listy Wi-Fi."],
            ["Bez odcięcia samego siebie", "aplikacja pyta każdy router o adres MAC telefonu i nie pozwala zablokować telefonu ani routera."],
          ] },
          { h: "Aplikacja", items: [
            ["Urządzenia", "wyszukiwanie, filtry, zmiana nazw i 30 dni historii ostatniej aktywności. Urządzenie widoczne na obu routerach łączy się w jeden wpis."],
            ["Przełączanie Wi-Fi", "łączy się z właściwą siecią dla każdego routera, czeka na odpowiedź routera i przechodzi na domyślną trasę, jeśli nie może się z nim połączyć."],
            ["Bezpieczeństwo", "hasła do routerów są szyfrowane w Android Keystore (AES-GCM) i nigdy nie opuszczają telefonu."],
            ["Diagnostyka", "dziennik zdarzeń w aplikacji i szczegóły błędów do skopiowania. Interfejs po polsku z angielskim tłumaczeniem."],
          ] },
          { h: "Zbudowana i przetestowana na telefonie", items: [
            ["Budowanie", "Gradle 8.9, AGP 8.5.2, Kotlin 2.0.21 i Compose na Linuksie ARM64 w Termuxie. Jedna komenda buduje, podpisuje i kopiuje APK do Pobranych."],
            ["Testy", "protokoły najpierw sprawdzone skryptami w Pythonie na prawdziwych routerach, potem przeniesione do Kotlina. Test JVM loguje się do prawdziwego routera, blokuje i odblokowuje fałszywy adres MAC i sprawdza ochronę przed zablokowaniem siebie."],
            ["Na prawdziwym sprzęcie", "blokowanie i odblokowywanie działa na obu routerach, a automatyczne przełączanie Wi-Fi działa na Androidzie 17."],
          ] },
        ],
      },
    },
  },
  {
    title: "VictusControl",
    tags: ["C#", ".NET", "Reverse engineering", "HID++", "Claude Code"],
    links: [],
    icon: "/assets/img/victus-control/icon.svg",
    shotCols: 3, // one tall shot, same as the phone setup card
    shotRatio: "425 / 996",
    shots: [
      { src: "/assets/img/victus-control/shot-1.webp", alt: { en: "The VictusControl tray popup: Quiet, Balanced and Performance modes, max fan, battery care and other BIOS switches, battery health 88%, and the G502 X mouse section with DPI steps, sniper DPI, polling rate and a clickable drawing of the mouse for remapping buttons.", pl: "Okienko VictusControl z zasobnika: tryby Quiet, Balanced i Performance, maksymalny wentylator, ochrona baterii i inne przełączniki BIOS-u, kondycja baterii 88% oraz sekcja myszy G502 X z krokami DPI, DPI snajperskim, częstotliwością odpytywania i klikalnym rysunkiem myszy do przypisywania przycisków." } },
    ],
    en: "A 65 KB Windows tray app that replaces HP OMEN Gaming Hub, myHP and Logitech G HUB on my HP Victus 15. With Claude Code I decompiled the vendor software to find how it talks to the hardware, then rebuilt only the parts Windows can't already do: BIOS performance modes, fans, battery care and the mouse's DPI, polling rate and buttons. No frameworks or installers. It uses 45–60 MB of RAM where OMEN Gaming Hub alone used about 390 MB, and the cleanup freed about 13 GB of disk.",
    pl: "Aplikacja w zasobniku Windows ważąca 65 KB, która zastępuje HP OMEN Gaming Hub, myHP i Logitech G HUB na moim HP Victus 15. Razem z Claude Code zdekompilowałem oprogramowanie producentów, żeby sprawdzić, jak rozmawia ze sprzętem, i odtworzyłem tylko to, czego Windows sam nie potrafi: tryby wydajności z BIOS-u, wentylatory, ochronę baterii oraz DPI, częstotliwość odpytywania i przyciski myszy. Bez frameworków i instalatorów. Zużywa 45–60 MB RAM-u, gdy sam OMEN Gaming Hub brał około 390 MB, a sprzątanie zwolniło około 13 GB na dysku.",
    details: {
      en: {
        summary: "How it works",
        groups: [
          { h: "Laptop (HP BIOS)", items: [
            ["Performance modes", "Quiet, Balanced and Performance change the BIOS fan and power profile and the GPU's extra power boost, which Windows' own power modes don't touch."],
            ["Fans and sensors", "a max fan switch, live fan speeds, and GPU temperature and load through NVIDIA's NVML."],
            ["BIOS options", "battery care, fans always on and F1–F12 without Fn, plus battery wear, capacity and charge cycles. The laptop's hub key now opens this app."],
          ] },
          { h: "Mouse (Logitech G502 X)", items: [
            ["Settings", "DPI steps, starting DPI, sniper DPI and polling rate, with a live DPI readout."],
            ["Extra DPI", "steps above the sensor's 25,600 limit use Windows pointer acceleration, every step is scaled to match, and boosted steps turn amber."],
            ["Buttons", "remapped on a clickable drawing of the mouse: mouse buttons, DPI functions, media keys or recorded shortcuts."],
            ["On the mouse", "everything is saved to the mouse's own memory, so it works with no software running, even on other PCs."],
          ] },
          { h: "Reverse engineering", items: [
            ["HP side", "I decompiled OMEN Gaming Hub's .NET libraries with a small instruction-level dumper I wrote in PowerShell. That showed HP's private BIOS commands for thermal modes, max fan, GPU power boost and the graphics switch, each tested on the real hardware before use."],
            ["Logitech side", "I mapped the HID++ 2.0 protocol and the G502 X's profile memory by reading its storage directly: DPI table, polling rate, button bindings and the CRC. The app writes only the bytes it changes and reads them back to verify."],
            ["Stack", "C# on .NET Framework, compiled with the compiler built into Windows. A custom-drawn dark popup; hardware through WMI (HP BIOS), raw HID calls through the Windows API (mouse) and NVML (GPU)."],
          ] },
          { h: "Problems solved", items: [
            ["13-second open", "almost all of it was HP's slow BIOS-settings interface. Now the popup shows cached values instantly, refreshes in about 0.7 s, and reads the slow settings once at startup."],
            ["Mouse jam", "after a few saves the mouse's settings channel stopped answering, because .NET file streams leaked unfinished reads. Raw Windows I/O that always cancels unanswered requests fixed it, confirmed by a stress test."],
            ["Hidden bindings", "G HUB had been covering leftover bindings (the DPI buttons sent Ctrl+C and Ctrl+V). I restored the factory layout from the mouse's read-only memory."],
            ["Polish Windows", "the admin check broke because the Administrators group has a translated name, so the scripts use a language-independent check."],
          ] },
          { h: "Upkeep", items: [
            ["Guard script", "removes anything Windows updates bring back and blocks automatic manufacturer-app installs. 30+ bloat apps and services stay removed."],
            ["Reinstall", "a one-click script restores everything after reinstalling Windows, and offers Logitech's driver only if a racing wheel is plugged in."],
          ] },
        ],
      },
      pl: {
        summary: "Jak to działa",
        groups: [
          { h: "Laptop (BIOS HP)", items: [
            ["Tryby wydajności", "Quiet, Balanced i Performance zmieniają profil wentylatorów i zasilania w BIOS-ie oraz dodatkowy boost mocy GPU, czego nie robią tryby zasilania Windowsa."],
            ["Wentylatory i czujniki", "przełącznik maksymalnego wentylatora, obroty na żywo oraz temperatura i obciążenie GPU przez NVML od NVIDII."],
            ["Opcje BIOS-u", "ochrona baterii, stale włączone wentylatory i F1–F12 bez Fn, do tego zużycie, pojemność i liczba cykli baterii. Klawisz hub na laptopie otwiera teraz tę aplikację."],
          ] },
          { h: "Mysz (Logitech G502 X)", items: [
            ["Ustawienia", "kroki DPI, DPI startowe, DPI snajperskie i częstotliwość odpytywania, z podglądem DPI na żywo."],
            ["Dodatkowe DPI", "kroki powyżej limitu sensora 25 600 korzystają z przyspieszenia wskaźnika Windowsa, każdy krok jest do tego przeskalowany, a podbite kroki świecą na bursztynowo."],
            ["Przyciski", "przypisywane na klikalnym rysunku myszy: przyciski myszy, funkcje DPI, klawisze multimedialne albo nagrane skróty klawiszowe."],
            ["W pamięci myszy", "wszystko zapisuje się w pamięci samej myszy, więc działa bez żadnego programu, także na innych komputerach."],
          ] },
          { h: "Inżynieria wsteczna", items: [
            ["Strona HP", "zdekompilowałem biblioteki .NET OMEN Gaming Hub małym narzędziem do zrzutu instrukcji, które napisałem w PowerShellu. Tak znalazłem prywatne komendy BIOS-u HP do trybów termicznych, maksymalnego wentylatora, boostu mocy GPU i przełącznika grafiki, każdą sprawdzoną na prawdziwym sprzęcie przed użyciem."],
            ["Strona Logitecha", "rozpisałem protokół HID++ 2.0 i pamięć profili G502 X, czytając ją bezpośrednio: tablicę DPI, częstotliwość odpytywania, przypisania przycisków i sumę kontrolną CRC. Aplikacja zapisuje tylko zmienione bajty i sprawdza je ponownym odczytem."],
            ["Technologie", "C# na .NET Framework, kompilowany kompilatorem wbudowanym w Windowsa. Ciemne okienko rysowane od zera; sprzęt przez WMI (BIOS HP), surowe wywołania HID przez Windows API (mysz) i NVML (GPU)."],
          ] },
          { h: "Rozwiązane problemy", items: [
            ["13 sekund otwierania", "prawie cały ten czas zajmował wolny interfejs ustawień BIOS-u HP. Teraz okienko od razu pokazuje zapamiętane wartości, odświeża je w około 0,7 s, a wolne ustawienia czyta raz przy starcie."],
            ["Zawieszona mysz", "po kilku zapisach kanał ustawień myszy przestawał odpowiadać, bo strumienie plików .NET gubiły niedokończone odczyty. Naprawiło to surowe I/O Windowsa, które zawsze anuluje zapytania bez odpowiedzi, co potwierdził test obciążeniowy."],
            ["Ukryte przypisania", "G HUB zasłaniał stare przypisania (przyciski DPI wysyłały Ctrl+C i Ctrl+V). Przywróciłem fabryczny układ z pamięci tylko do odczytu myszy."],
            ["Polski Windows", "sprawdzanie uprawnień admina się psuło, bo grupa Administratorzy ma przetłumaczoną nazwę, więc skrypty używają sprawdzenia niezależnego od języka."],
          ] },
          { h: "Utrzymanie", items: [
            ["Skrypt strażnik", "usuwa wszystko, co przywracają aktualizacje Windowsa, i blokuje automatyczną instalację aplikacji producentów. Ponad 30 zbędnych aplikacji i usług nie wraca."],
            ["Reinstalacja", "skrypt jednym kliknięciem przywraca wszystko po ponownej instalacji Windowsa, a sterownik Logitecha proponuje tylko wtedy, gdy podłączona jest kierownica."],
          ] },
        ],
      },
    },
  },
  {
    title: { en: "Claude Code on my phone", pl: "Claude Code na telefonie" },
    tags: ["Termux", "Linux", "ADB", "Gradle"],
    links: [],
    shotCols: 3, // one tall shot; keeps it thumbnail-sized like the router app's on narrow screens
    shotRatio: "1344 / 2992",
    shots: [
      { src: "/assets/img/phone-setup/shot-1.webp", alt: { en: "Claude Code in Termux on the phone: told that everything works, it updates its project notes, suggests lines for this write-up, then copies the whole text to the phone's clipboard with termux-clipboard-set.", pl: "Claude Code w Termuxie na telefonie: po informacji, że wszystko działa, aktualizuje notatki projektu, proponuje zdania do tego opisu, a potem kopiuje cały tekst do schowka telefonu przez termux-clipboard-set." } },
    ],
    en: "My Android dev setup runs entirely on a Pixel 9 Pro XL. Claude Code runs in Linux inside Termux, writes, builds and installs apps there, and controls the phone itself over ADB: screenshots, taps, typing and installs. Router Control, Fika Lingo (an offline Swedish course) and the demo game Hobo Hunt were all built this way.",
    pl: "Całe moje środowisko do tworzenia aplikacji na Androida działa na Pixelu 9 Pro XL. Claude Code działa w Linuksie w Termuxie, tam pisze, buduje i instaluje aplikacje, a samym telefonem steruje przez ADB: zrzuty ekranu, dotknięcia, pisanie i instalacja. Tak powstały Router Control, Fika Lingo (offline'owy kurs szwedzkiego) i demo gry Hobo Hunt.",
    details: {
      en: {
        summary: "How it works",
        groups: [
          { h: "Linux on Android", items: [
            ["Termux + PRoot", "a full ARM64 Linux running as root. Claude Code works in its shell: reading and writing files, running builds and calling tools."],
            ["ADB to itself", "with wireless debugging on, the phone connects to itself on 127.0.0.1:5555. The agent takes screenshots and looks at them, taps and types, installs the APKs it builds and reads device and app state. The ADB server can't start inside PRoot, so it starts in plain Termux and the agent connects to it."],
            ["Memory", "the agent keeps notes between sessions on how each project builds, which protocols are confirmed and what broke before, so each session picks up where the last one stopped."],
          ] },
          { h: "Building Android apps on ARM", items: [
            ["Toolchain", "Android SDK, JDK 17, Gradle 8.9 and AGP 8.5.2 with Kotlin and Jetpack Compose."],
            ["aapt2 under qemu", "Google ships aapt2 only for x86, so it runs through qemu-x86_64 emulation and Gradle is pointed at that wrapper."],
            ["Without Gradle", "a fully manual pipeline too: aapt2 → javac → d8 → zipalign → apksigner."],
            ["No Chromium", "Chromium and Playwright don't run on ARM Termux, so a lightweight headless browser (Obscura) and httpx + lxml handle the web."],
          ] },
        ],
      },
      pl: {
        summary: "Jak to działa",
        groups: [
          { h: "Linux na Androidzie", items: [
            ["Termux + PRoot", "pełny Linux ARM64 działający jako root. Claude Code pracuje w jego powłoce: czyta i zapisuje pliki, uruchamia buildy i wywołuje narzędzia."],
            ["ADB do samego siebie", "z włączonym debugowaniem bezprzewodowym telefon łączy się sam ze sobą na 127.0.0.1:5555. Agent robi zrzuty ekranu i je ogląda, dotyka i pisze, instaluje zbudowane APK i odczytuje stan urządzenia i aplikacji. Serwer ADB nie wystartuje w PRoot, więc startuje w zwykłym Termuxie, a agent się do niego łączy."],
            ["Pamięć", "agent zapisuje notatki między sesjami: jak buduje się każdy projekt, które protokoły są potwierdzone i co się wcześniej psuło, więc każda sesja zaczyna tam, gdzie skończyła poprzednia."],
          ] },
          { h: "Budowanie aplikacji na ARM", items: [
            ["Narzędzia", "Android SDK, JDK 17, Gradle 8.9 i AGP 8.5.2 z Kotlinem i Jetpack Compose."],
            ["aapt2 przez qemu", "Google wydaje aapt2 tylko na x86, więc działa przez emulację qemu-x86_64, a Gradle korzysta z tej nakładki."],
            ["Bez Gradle'a", "do tego w pełni ręczny pipeline: aapt2 → javac → d8 → zipalign → apksigner."],
            ["Bez Chromium", "Chromium i Playwright nie działają na ARM w Termuxie, więc stronami zajmuje się lekka przeglądarka headless (Obscura) oraz httpx + lxml."],
          ] },
        ],
      },
    },
  },
  {
    title: "Fika Lingo",
    tags: ["JavaScript", "Java", "Android", "Claude Code"],
    links: [],
    icon: "/assets/img/fika-lingo/icon.webp",
    shotRatio: "1344 / 2992",
    shots: [
      { src: "/assets/img/fika-lingo/shot-1.webp", alt: { en: "The home screen: a daily goal, a reindeer mascot saying 8 words are ready to review, and the first unit's lesson path: Greetings, Yes and no, About me.", pl: "Ekran główny: dzienny cel, maskotka renifer mówiąca, że 8 słów czeka na powtórkę, i ścieżka lekcji pierwszej części: Powitania, Tak i nie, O mnie." } },
      { src: "/assets/img/fika-lingo/shot-2.webp", alt: { en: "A new phrase card: Ja, pronounced yah, meaning Yes, with normal and slow audio buttons and a tip to say it out loud.", pl: "Karta nowej frazy: Ja, wymawiane jak „ja”, czyli Tak, z przyciskami zwykłego i wolnego odtwarzania i radą, żeby powiedzieć to na głos." } },
      { src: "/assets/img/fika-lingo/shot-3.webp", alt: { en: "A multiple-choice question: what does Ja mean, with Yes please, Not, No thanks and Yes as options.", pl: "Pytanie wielokrotnego wyboru: co znaczy Ja, z odpowiedziami Yes please, Not, No thanks i Yes." } },
      { src: "/assets/img/fika-lingo/shot-4.webp", alt: { en: "Building the Swedish for Bye from word tiles: Hej då, with hållplats, kvitto and kaffe as distractors, and a streak counter at 7.", pl: "Układanie po szwedzku Bye z kafelków: Hej då, z hållplats, kvitto i kaffe jako zmyłkami i licznikiem serii na 7." } },
      { src: "/assets/img/fika-lingo/shot-5.webp", alt: { en: "A typing exercise: write Thank you very much in Swedish, with å, ä and ö buttons above the keyboard.", pl: "Ćwiczenie pisania: napisz po szwedzku Thank you very much, z przyciskami å, ä i ö nad klawiaturą." } },
      { src: "/assets/img/fika-lingo/shot-6.webp", alt: { en: "A lesson tip from the reindeer: Swedish has no everyday word for please, so you add tack instead, as in Ja tack and En kaffe, tack.", pl: "Wskazówka renifera: szwedzki nie ma codziennego słowa na proszę, więc dodaje się tack, jak w Ja tack i En kaffe, tack." } },
    ],
    en: "An offline Swedish course for Android that I made for a trip to Sweden: the basics plus real travel situations like the bar, the checkout, restaurants, transport, hotels and emergencies. It's built around recall rather than tapping: you type translations, write down what you hear and type your own replies to characters, graded by a forgiving checker that explains every slip. Built with Claude Code on my phone. No internet permission, and the whole APK is about 40 KB.",
    pl: "Offline'owy kurs szwedzkiego na Androida, który zrobiłem na wyjazd do Szwecji: podstawy plus prawdziwe sytuacje z podróży, jak bar, kasa w sklepie, restauracja, transport, hotel i nagłe wypadki. Opiera się na przypominaniu, a nie klikaniu: wpisujesz tłumaczenia, zapisujesz to, co słyszysz, i sam odpowiadasz postaciom, a wyrozumiały sprawdzacz tłumaczy każdy błąd. Zbudowany z Claude Code na moim telefonie. Bez uprawnienia do internetu, a cały APK waży około 40 KB.",
    details: {
      en: {
        summary: "How it works",
        groups: [
          { h: "Learning", items: [
            ["Spaced repetition", "a Leitner system with review gaps of 0, 1, 2, 4, 8, 16, 35 and 90 days. It teaches 3 words, tests those 3, puts missed answers back in the queue and mixes words that are due into new lessons."],
            ["9 exercise types", "intro, Swedish→English, English→Swedish, listening, word tiles, typing, dictation, picking a reply in a conversation, and typing your own reply."],
            ["Typing grader", "lines your words up with the right answer and accepts å/ä/ö slips, small typos, en/ett mix-ups and missing or extra word endings, explaining each one. Missing words, wrong words and wrong word order count as wrong, with the reason. On Hard, accent mistakes count as wrong too."],
            ["Difficulty", "Easy, Medium and Hard change how many exercises are typed and how hard the conversations are."],
            ["Offline voice", "Android text-to-speech, using an offline Swedish voice when one is installed. A \"Can't listen now\" mode swaps audio exercises for other types for 15 minutes."],
            ["Content", "2 units, 11 lessons and 145 phrases and dialogue lines, plus a searchable phrasebook and a 154-word tap-to-translate dictionary. The Swedish and the cultural details were fact-checked against online sources. Each course is one data file, so more languages can be added."],
            ["Game feel", "a reindeer mascot, a character for each lesson (a cashier, a bartender and others), sound effects, confetti, combos, a streak, a daily goal and dark mode."],
          ] },
          { h: "Built on the phone", items: [
            ["App", "plain HTML, CSS and JavaScript (about 540 lines of engine, grader and course data) inside a Java WebView wrapper of about 110 lines. A JavaScript bridge gives the page Android's text-to-speech, the system dark-mode setting and the Android 15 edge-to-edge layout."],
            ["No Gradle", "a manual pipeline: node check.js (checks the course data and runs 16 grader tests) → javac → d8 → aapt2 under qemu → zipalign → apksigner, all in Linux inside Termux on ARM64."],
            ["One command", "fika builds and signs the APK, copies it to Downloads and installs it on the phone over ADB. The logic is tested in a headless browser before each build."],
          ] },
        ],
      },
      pl: {
        summary: "Jak to działa",
        groups: [
          { h: "Nauka", items: [
            ["Powtórki w odstępach", "system Leitnera z przerwami 0, 1, 2, 4, 8, 16, 35 i 90 dni. Uczy 3 słów, sprawdza te 3, wrzuca błędne odpowiedzi z powrotem do kolejki i miesza słowa do powtórki z nowymi lekcjami."],
            ["9 typów ćwiczeń", "wprowadzenie, szwedzki→angielski, angielski→szwedzki, słuchanie, kafelki ze słowami, pisanie, dyktando, wybór odpowiedzi w rozmowie i wpisanie własnej odpowiedzi."],
            ["Sprawdzanie pisania", "dopasowuje twoje słowa do poprawnej odpowiedzi i akceptuje pomyłki w å/ä/ö, drobne literówki, pomylone en/ett i brakujące lub dodatkowe końcówki, tłumacząc każdą z nich. Brakujące słowa, złe słowa i zła kolejność to błąd, z podanym powodem. Na poziomie Trudnym błędy w akcentach też się liczą."],
            ["Poziomy trudności", "Łatwy, Średni i Trudny zmieniają, ile ćwiczeń trzeba wpisywać i jak trudne są rozmowy."],
            ["Głos offline", "androidowa synteza mowy z offline'owym szwedzkim głosem, jeśli jest zainstalowany. Tryb „Nie mogę teraz słuchać” na 15 minut zamienia ćwiczenia z dźwiękiem na inne."],
            ["Treść", "2 części, 11 lekcji i 145 fraz i kwestii dialogowych, do tego wyszukiwarka fraz i słownik 154 słów z tłumaczeniem po dotknięciu. Szwedzki i szczegóły kulturowe sprawdzone w źródłach online. Każdy kurs to jeden plik z danymi, więc można dodać kolejne języki."],
            ["Klimat gry", "maskotka renifer, postać w każdej lekcji (kasjerka, barman i inni), efekty dźwiękowe, konfetti, combo, seria dni, dzienny cel i tryb ciemny."],
          ] },
          { h: "Zbudowany na telefonie", items: [
            ["Aplikacja", "czysty HTML, CSS i JavaScript (około 540 linii silnika, sprawdzania i danych kursu) w nakładce Java WebView liczącej około 110 linii. Most JavaScript daje stronie dostęp do syntezy mowy, systemowego trybu ciemnego i układu edge-to-edge z Androida 15."],
            ["Bez Gradle'a", "ręczny pipeline: node check.js (sprawdza dane kursu i uruchamia 16 testów sprawdzania) → javac → d8 → aapt2 przez qemu → zipalign → apksigner, wszystko w Linuksie w Termuxie na ARM64."],
            ["Jedna komenda", "fika buduje i podpisuje APK, kopiuje go do Pobranych i instaluje na telefonie przez ADB. Logika jest testowana w przeglądarce headless przed każdym buildem."],
          ] },
        ],
      },
    },
  },
  {
    title: { en: "Photo color-grading tool", pl: "Narzędzie do korekcji kolorów" },
    tags: ["Python", "Pillow", "NumPy"],
    links: [],
    icon: "/assets/img/photo-grading/icon.svg",
    shotCols: 1,
    shotRatio: "auto",
    shots: [
      { src: "/assets/img/photo-grading/shot-1.webp", w: 4634, h: 1152, alt: { en: "Before, natural and moody versions of a night flash photo: a man holding a cardboard shield on a park bench.", pl: "Wersja przed, naturalna i nastrojowa nocnego zdjęcia z lampą: mężczyzna z tekturową tarczą na ławce w parku." } },
      { src: "/assets/img/photo-grading/shot-2.webp", w: 3112, h: 1152, alt: { en: "Before and after: a night portrait in a vest, with the flash glare toned down and the background pushed into deep black.", pl: "Przed i po: nocny portret w kamizelce, ze złagodzonym światłem lampy i tłem zepchniętym w głęboką czerń." } },
      { src: "/assets/img/photo-grading/shot-3.webp", w: 3112, h: 1152, alt: { en: "Before and after: a man holding a crowbar under street lights, with softer skin tones and a darker sky.", pl: "Przed i po: mężczyzna z łomem pod latarniami, z łagodniejszymi odcieniami skóry i ciemniejszym niebem." } },
    ],
    en: "Splits a photo into sky, terrain and foreground zones and grades each one using researched color rules.",
    pl: "Dzieli zdjęcie na strefy nieba, terenu i pierwszego planu i koryguje każdą według sprawdzonych zasad koloru.",
  },
  {
    title: { en: "Short-video research pipeline", pl: "Pipeline do analizy krótkich wideo" },
    tags: ["Python", "Transcription", "AI"],
    links: [],
    en: "Finds reels by keyword and hashtag, transcribes them and condenses them into a written guide.",
    pl: "Wyszukuje rolki po słowach kluczowych i hashtagach, transkrybuje je i streszcza w pisemny poradnik.",
    // Real run, lightly trimmed. `details` renders as a collapsed <details>; items are [name, text].
    details: {
      en: {
        summary: "See an example run",
        prompt: "Find all the best Claude skills and plugins worth having",
        intro: "From 2 searches (119 reels) and 13 transcripts, mostly @nick_saraev and @petergriffin.ai, at 0.5–4M views each. Only a few official links were checked; the rest are named the way the reels name them. ✓ means it's already installed.",
        groups: [
          { h: "Coding workflow", items: [
            ["Superpowers ✓", "makes Claude plan first and check its own work before editing."],
            ["Ponytail ✓", "shorter output and fewer tokens; the reels claim about 50% savings."],
            ["Code Review ✓", "parallel agents look for bugs before you ship."],
            ["Agent Skills (Addy Osmani)", "24 skills for planning, coding, testing and publishing."],
            ["Context7 ✓", "up-to-date library docs, so Claude doesn't code against an old API."],
          ] },
          { h: "Memory and context", items: [
            ["Claude-Mem", "memory across sessions, so you stop re-explaining your project."],
            ["Graphify", "turns the codebase into a knowledge graph, so Claude stops re-reading the same files."],
          ] },
          { h: "Design and frontend", items: [
            ["Frontend Design ✓ (official Anthropic) and Impeccable", "give Claude real design taste."],
            ["Web Design Guidelines (Vercel)", "checks your UI against Vercel's design rules."],
            ["Playwright ✓", "Claude opens the browser, screenshots what it built and catches broken UI."],
          ] },
          { h: "Finding more", items: [
            ["Find Skills (skills.sh)", "describe the job and it finds and installs the right skill. It has a security-audit page, so check a skill there before installing it."],
            ["Anthropic's official skills pack ✓", "docx, pdf, pptx, xlsx and skill-creator."],
          ] },
          { h: "Connectors (MCP)", items: [
            ["Playwright ✓, Firecrawl, Supabase, Perplexity, Composio", "scraping, databases, research, and one connector for many apps."],
          ] },
          { h: "Security", items: [
            ["Strix", "attacks your own app the way a hacker would, to find its security holes."],
          ] },
          { h: "Skip these, even though the reels push them", items: [
            ["OmniRoute and Free LLM API", "the \"free unlimited tokens\" ones send your code to random free AI providers: a privacy risk and probably against those providers' terms."],
            ["Agent Reach", "reads X, LinkedIn and Instagram without an API by scraping them against their terms; accounts can get banned for it."],
          ] },
        ],
      },
      pl: {
        summary: "Zobacz przykładowe użycie",
        prompt: "Znajdź najlepsze skille i pluginy do Claude, które warto mieć",
        intro: "Z 2 wyszukiwań (119 rolek) i 13 transkrypcji, głównie @nick_saraev i @petergriffin.ai, po 0,5–4 mln wyświetleń. Oficjalne linki sprawdzone tylko dla kilku; reszta nazwana tak, jak w rolkach. ✓ oznacza, że już jest zainstalowany.",
        groups: [
          { h: "Praca z kodem", items: [
            ["Superpowers ✓", "Claude najpierw planuje i sprawdza własną pracę, zanim coś zmieni."],
            ["Ponytail ✓", "krótsze odpowiedzi i mniej tokenów; rolki mówią o ok. 50% oszczędności."],
            ["Code Review ✓", "równoległe agenty szukają błędów przed wydaniem."],
            ["Agent Skills (Addy Osmani)", "24 skille do planowania, kodowania, testów i publikacji."],
            ["Context7 ✓", "aktualna dokumentacja bibliotek, żeby Claude nie pisał pod stare API."],
          ] },
          { h: "Pamięć i kontekst", items: [
            ["Claude-Mem", "pamięć między sesjami, bez ciągłego tłumaczenia projektu od nowa."],
            ["Graphify", "zamienia kod w graf wiedzy, żeby Claude nie czytał w kółko tych samych plików."],
          ] },
          { h: "Design i frontend", items: [
            ["Frontend Design ✓ (oficjalny od Anthropic) i Impeccable", "dają Claude'owi prawdziwe wyczucie designu."],
            ["Web Design Guidelines (Vercel)", "sprawdza UI według zasad designu Vercela."],
            ["Playwright ✓", "Claude otwiera przeglądarkę, robi zrzuty tego, co zbudował, i łapie zepsute UI."],
          ] },
          { h: "Szukanie kolejnych", items: [
            ["Find Skills (skills.sh)", "opisujesz zadanie, a on znajduje i instaluje właściwy skill. Ma stronę audytu bezpieczeństwa, więc warto tam sprawdzić skill przed instalacją."],
            ["Oficjalny pakiet skilli Anthropic ✓", "docx, pdf, pptx, xlsx i skill-creator."],
          ] },
          { h: "Konektory (MCP)", items: [
            ["Playwright ✓, Firecrawl, Supabase, Perplexity, Composio", "scraping, bazy danych, research i jeden konektor do wielu aplikacji."],
          ] },
          { h: "Bezpieczeństwo", items: [
            ["Strix", "atakuje twoją aplikację jak haker, żeby znaleźć luki."],
          ] },
          { h: "Lepiej pominąć, mimo że rolki je polecają", items: [
            ["OmniRoute i Free LLM API", "te od „darmowych nielimitowanych tokenów” wysyłają twój kod do przypadkowych darmowych dostawców AI: ryzyko dla prywatności i pewnie łamanie ich regulaminów."],
            ["Agent Reach", "czyta X, LinkedIn i Instagram bez API, scrapując je wbrew regulaminom; konta mogą dostać bana."],
          ] },
        ],
      },
    },
  },
  {
    title: { en: "Local LLMs", pl: "Lokalne modele LLM" },
    tags: ["Ollama", "OpenCode", "Qwen3", "gpt-oss"],
    links: [],
    shotRatio: "1916 / 1015",
    shots: [
      { src: "/assets/img/local-llms/shot-4.webp", alt: { en: "GPT-OSS 20B Agent in OpenCode writes a short Python script that deletes every file without _sanitized in its name from a folder, runs it, and when asked to check, reads the folder and confirms only the sanitized files are left.", pl: "GPT-OSS 20B Agent w OpenCode pisze krótki skrypt w Pythonie, który usuwa z folderu wszystkie pliki bez _sanitized w nazwie, uruchamia go, a poproszony o sprawdzenie czyta folder i potwierdza, że zostały tylko pliki sanitized." } },
      { src: "/assets/img/local-llms/shot-3.webp", alt: { en: "OpenCode with the local Qwen3 8B Agent: asked to make a txt file that says hi on the desktop, it writes Desktop\\hi.txt and confirms the path.", pl: "OpenCode z lokalnym Qwen3 8B Agent: poproszony o plik txt z napisem hi na pulpicie, zapisuje Desktop\\hi.txt i podaje ścieżkę." } },
      { src: "/assets/img/local-llms/shot-1.webp", alt: { en: "OpenCode's start screen with GPT-OSS 20B Agent selected as the model, running on Ollama locally, and one MCP server connected.", pl: "Ekran startowy OpenCode z wybranym modelem GPT-OSS 20B Agent działającym lokalnie w Ollamie i jednym podłączonym serwerem MCP." } },
    ],
    en: "Qwen3 8B and gpt-oss 20B running offline on my laptop through Ollama and driven as coding agents in OpenCode, with an MCP server connected for extra tools. Both use my own agent builds with larger context windows (32K and 64K tokens).",
    pl: "Qwen3 8B i gpt-oss 20B działające offline na moim laptopie przez Ollamę i używane jako agenci kodujący w OpenCode, z podłączonym serwerem MCP z dodatkowymi narzędziami. Oba w moich wersjach agentowych z większym oknem kontekstu (32K i 64K tokenów).",
  },
  {
    title: "Dziadek Komodor",
    tags: ["Web", "Discord webhooks"],
    links: [{ kind: "web", url: "https://dziadekkomodor.pl" }],
    icon: "/assets/img/dziadek-komodor/logo.webp",
    shots: [
      { src: "/assets/img/dziadek-komodor/shot-1.webp", alt: { en: "The repair bench: an opened laptop, a graphics card and a PC with its side panel off.", pl: "Stanowisko naprawcze: otwarty laptop, karta graficzna i komputer bez bocznego panelu." } },
      { src: "/assets/img/dziadek-komodor/shot-5.webp", alt: { en: "The two of us fitting a graphics card into a customer's PC in the workshop.", pl: "We dwóch montujemy kartę graficzną w komputerze klienta w warsztacie." } },
      { src: "/assets/img/dziadek-komodor/shot-6.webp", alt: { en: "Handling orders at the desk in the shop.", pl: "Obsługa zamówień przy biurku w firmie." } },
      { src: "/assets/img/dziadek-komodor/shot-2.webp", alt: { en: "A white custom PC build with liquid cooling and an RTX graphics card.", pl: "Biały komputer na zamówienie z chłodzeniem wodnym i kartą RTX." } },
      { src: "/assets/img/dziadek-komodor/shot-3.webp", alt: { en: "A black PC build with an MSI liquid cooler and sleeved cables.", pl: "Czarny komputer z chłodzeniem wodnym MSI i oplecionymi kablami." } },
      { src: "/assets/img/dziadek-komodor/shot-4.webp", alt: { en: "A laptop opened up for repair, with the motherboard and fan exposed.", pl: "Laptop rozebrany do naprawy, z odsłoniętą płytą główną i wentylatorem." } },
    ],
    en: "Website for the repair business I co-founded: contact forms that post to Discord, plus business email.",
    pl: "Strona firmy, którą współprowadzę: formularze kontaktowe wysyłane na Discorda i firmowy e-mail.",
  },
  {
    title: "Long Distance",
    tags: ["Ableton", "Music production"],
    links: [{ kind: "spotify", url: "https://open.spotify.com/track/2VzxuABljcDdISWfQ4kG0j" }],
    en: "An original single I produced and mixed in Ableton.",
    pl: "Mój własny singiel, wyprodukowany i zmiksowany w Abletonie.",
  },
];

export const press = [
  {
    creator: "H2ODelirious",
    subs: { en: "13.7M", pl: "13,7 mln" },
    title: "LONGEST NECK ROBLOX ASTRONAUTS!",
    views: { en: "855K+", pl: "855 tys.+" },
    id: "Z9E9MepRah8",
    game: "Long Neck Testing",
  },
  {
    creator: "Tyler & Snowi",
    subs: { en: "6.57M", pl: "6,57 mln" },
    title: "HOW LONG CAN WE LIVE..??",
    views: { en: "4M+", pl: "4 mln+" },
    id: "3F3zbz0u2dE",
    game: "Every Second You Get Older",
  },
];

export const about = {
  en: [
    "Game developer from Bydgoszcz, Poland. I’ve been making Roblox games since 2018, and from 2023 to 2025 I led a Roblox studio team. In 2026 I founded Piegeon and now ship Unity games to Google Play on my own: code, art, audio, monetization, publishing and trailers.",
    "I’m also co-founder of Dziadek Komodor, a PC and electronics repair business, and I build AI-assisted tools with Claude Code.",
    "Polish native, fluent English. Open to Unity, game developer and mobile roles in Bydgoszcz or remote.",
  ],
  pl: [
    "Twórca gier z Bydgoszczy. Robię gry na Robloxie od 2018 roku, a w latach 2023–2025 prowadziłem zespół robloxowego studia. W 2026 założyłem Piegeon i sam wydaję gry Unity w Google Play: kod, grafika, dźwięk, monetyzacja, publikacja i zwiastuny.",
    "Jestem też współzałożycielem Dziadek Komodor, firmy naprawiającej komputery i elektronikę, i buduję narzędzia z pomocą AI w Claude Code.",
    "Polski ojczysty, angielski płynny. Szukam pracy jako Unity / game developer / mobile, w Bydgoszczy lub zdalnie.",
  ],
};

export const skills = [
  {
    en: "Engines and languages", pl: "Silniki i języki",
    items: ["Unity (2D, URP)", "Roblox Studio", "C#", "Luau / Lua", "Python", "SQL"],
  },
  {
    en: "Gameplay", pl: "Rozgrywka",
    items: {
      en: ["Multiplayer", "UI/UX", "Level design", "Game design and balancing", "Optimization", "Shaders / VFX", "Localization"],
      pl: ["Multiplayer", "UI/UX", "Level design", "Projektowanie i balans gier", "Optymalizacja", "Shadery / VFX", "Lokalizacja"],
    },
  },
  {
    en: "Mobile and monetization", pl: "Mobile i monetyzacja",
    items: {
      en: ["Android", "Google Play Console", "AdMob / LevelPlay", "Unity IAP", "Play Games Services", "Game economy", "A/B testing", "Analytics"],
      pl: ["Android", "Google Play Console", "AdMob / LevelPlay", "Unity IAP", "Play Games Services", "Ekonomia gry", "Testy A/B", "Analityka"],
    },
  },
  {
    en: "Tools", pl: "Narzędzia",
    items: ["Git / GitHub", "DOTween", "Addressables", "REST APIs", "Claude Code"],
  },
  {
    en: "Art and media", pl: "Grafika i media",
    items: {
      en: ["Photoshop", "Pixel art", "Blender", "Premiere Pro", "Ableton", "Sound design"],
      pl: ["Photoshop", "Pixel art", "Blender", "Premiere Pro", "Ableton", "Sound design"],
    },
  },
];

// Certificates under Skills. `url` is optional; add the rest when Albert sends the links.
export const certs = [
  {
    en: "Certifications", pl: "Certyfikaty",
    items: [
      { name: "Google Play Academy: Store Listing Certificate", url: "https://www.credential.net/699e9cd8-2aa4-4ca4-bc17-d2e6afff0113", badge: "/assets/img/certs/google-play-store-listing.webp" },
      { name: "Google Ads Search Certification", url: "https://skillshop.credential.net/4f9c83ba-3b76-4941-8209-4cc27e855ac5", badge: "/assets/img/certs/google-ads-search.webp" },
      { name: "Google Ads Apps Certification", url: "https://skillshop.credential.net/d827e3e5-f944-4270-b216-04708cf0d0ba", badge: "/assets/img/certs/google-ads-apps.webp" },
      { name: "HubSpot Inbound Sales Certification", url: "https://app-eu1.hubspot.com/academy/achievements/7l9wl7wy/en/1/albert-cynarzewski/inbound-sales-certified", badge: "/assets/img/certs/hubspot-inbound-sales.webp" },
      { name: { en: "EF SET English: C1 Advanced, 64/100", pl: "EF SET, angielski: C1 (zaawansowany), 64/100" }, url: "https://cert.efset.org/en/Wm1C9P" },
    ],
  },
  {
    en: "Courses & badges", pl: "Kursy i odznaki",
    items: [
      { name: "Google Skills: Introduction to Generative AI", url: "https://www.skills.google/public_profiles/bd495e25-e94c-4339-b56e-71cf819a69b6/badges/30006631", badge: "/assets/img/certs/google-skills-gen-ai.webp" },
      { name: "Cisco: Introduction to Cybersecurity", url: "https://www.credly.com/badges/e9a6577b-7d3d-463c-9ae3-bfb894f47a2e/public_url", badge: "/assets/img/certs/cisco-intro-cybersecurity.webp" },
      { name: "Get Started with Google AdMob", url: "https://skillshop.credential.net/d1283b2a-81ec-4ad3-8bec-9329d8c78142", badge: "/assets/img/certs/google-admob.webp" },
      {
        name: "Anthropic Academy (12)",
        items: [
          ["Claude 101", "239a6bwfgfvq"], ["Claude Code 101", "9p35jd5crfch"], ["Claude Platform 101", "ry6c3o2qhbt2"],
          ["Introduction to Claude Cowork", "732jgc8j58on"], ["Claude Code in Action", "h6pz4emepg4o", "/assets/img/certs/anthropic-claude-code.svg"],
          ["AI Fluency: Framework & Foundations", "va9iou9yabe4"], ["Building with the Claude API", "77bbbkw2tk7t"],
          ["Introduction to Model Context Protocol", "u9r3ytcrxubp"], ["Introduction to agent skills", "b6jqvncd7v26"],
          ["Introduction to subagents", "6bkhxf3w8axn"], ["AI Fluency for Builders", "p4cafebxssfa"], ["AI Fluency for Creative Work", "thrwnw4jckev"],
        ].map(([name, id, badge]) => ({ name, url: `https://verify.skilljar.com/c/${id}`, badge })),
      },
    ],
  },
];
