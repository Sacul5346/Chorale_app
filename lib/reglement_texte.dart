import 'reglement.dart';

/// Texte d'origine du règlement (Fitsipika KTKFA, taom-baovao 2026),
/// transcrit du document du bureau. Repères de mise en forme : voir
/// [analyserTexte]. Le chef peut le modifier depuis l'app.
const reglementParDefaut = Reglement(
  version: 1,
  sousTitre:
      'Ifampifehezana ato amin’ny Fikambanana Masina — natao nandritra ny '
      'fifampiarahabana taom-baovao 2026',
  sections: [
    SectionReglement('Vaomieran’ny Soratra Masina', '''
## I- Tsy fahatongavana
Tsy maintsy hatrehin’ny mpikambana ny fotoana rehetra mba hahafantarany ny fiainan’ny fikambanana no sady hanamafisana ny fifandraisana sy ny firaisan-kina.
Noho izany dia notapahana izao fitsipika izao mba ho lamina sy fanamafisana ny lanjan’ny fikambanana :
### 1- Ny tsy fahatongavana tsy nahazoana fialan-tsiny na antony mazava mialoha mandritra ny fampianarana na vavaka
- Mamaky baiboly : ny Vaomieran’ny Soratra Masina no manome ny boky ho vakina ka fintinina amin’ny mpikambana izany amin’ny fotoana izay tapahan’izy ireo.
### 2- Tsy fahatongavana nahazoana fialan-tsiny na antony mazava mialoha mandritra ny fampianarana na vavaka
- Tsy tokony hatetika ny toy izany (in-2 mifanesy) fa raha tsy izany dia miafara amin’ny fiantsoana manokana mba ahafahana mandray fanapahan-kevitra.
### Ho an’ny mpitarika fotoana manokana
- Rehefa tsy tonga ka tsy namindra andraikitra dia mitarika fotoana in-2 mifanesy.
- Raha mbola tsy manaraka izany dia mividy testamenta vaovao ho an’izay tanora tsy manana no mbola mitarika in-2 mifanesy ihany.
## II- Fahataràna
Mila fiomanana sy fahavononana ny fivavahana ka tsy misy olona manana alalana ho tara raha tsy nandefa fialan-tsiny mialohan’ny fotoana. Noho izany dia :
- Rehefa tara dia mivavaka eo alohan’ny mpikambana rehetra sady mitarika amin’ny fotoana manaraka (tsy manapaka ny fotoana anefa ny fandehanana manatanteraka ilay vavaka fa miandry fiantsoan’ny mpitarika na ny chef).
## III- Fampiasàna finday
Zava-dehibe amin’ny fiainan’ny fikambanana ny vavaka ka ilàna fifantohana. Noho izany, tsy misy mahazo mampiasa finday amin’ny tsy tokony ilàna azy.
- Ny finday rehetra dia angonina amin’ny toerana iray (ambony latabatra) ka tsy hatao « silencieux » fa asiana sonnerie.
- Raha misy appel na message mila alefa na raisina na valiana dia mihera am-panajana ka mivoaka moramora mamita izany dia miverina avy eo ka mamerina ny finday amin’ny toerana nametrahana azy.
- Averin’ny tompon’andraikitra ny finday aorian’ny fotoana rehetra.
- Ny mpitarika ihany koa dia voakasik’izany ka tsy maintsy manaraka sy manatanteraka ny lamina rehetra.
## IV- Fampianarana sy tafika masina
Ny Jerosalemako aloha, izany hoe miatomboka ato anatin’ny fikambanana ny asa fitoriana sy fampianarana mba ahazoana hery hentina hiady amin’ny fahavalo dia ny devoly izany.
Ka notapahana ho toy izao ny programme amin’izany :
- Mandamina programa famakiana baiboly ny Vaomieran’ny Soratra Masina ka mizara « groupe » dia manao famintinana izany isam-bolana.
- Fampianarana miaraka amin’ny Ray aman-dreny Pastora : isaky ny Alakamisy voalohan’ny volana.
- Fampianarana miaraka amin’ny Filohan’ny Fikambanana : isaky ny Sabotsy fahatelon’ny volana.
- Tafika Masina : isaky ny Sabotsy faharoan’ny volana (OBLIGATOIRE HO AN’NY REHETRA).
! Ny tsy fanarahana ireo rehetra ireo dia mampiakatra birao avy hatrany !'''),
    SectionReglement('Vaomieran’ny Fitaovana', '''
Amin’ny maha fikambanana masina ity fikambanana ity dia manana ny fitaovana sy fananana iombonana izy ka tsy maintsy arahana ny lamina izay hapetraky ny Vaomiera mandrindra izany mba hahafahana mampandroso ny asan’Andriamanitra.
Ireto avy ary ny lamina mahakasika izany :
## I- Tenue
Isaky ny lanonana dia manao fanamiana iraisana ny fikambanana ka misy tompon’andraikitra mandrindra izany izay arahan’ny be sy ny maro ny fanapahan-keviny.
### 1- Tsy fanarahana
- Tsy mahazo manatanteraka ny asa fitoriana fa kosa manao ny anjara asa izay anirahana azy (mandefa feon-kira, mitondra ny fitaovana mandritra ny fivoahana…).
- Manatona ny VF ny mpikambana manana olana amin’ny resaka fanamiana.
### 2- Tsy famerenana
Tsy maintsy averina ny fanamiana aorian’ny fotoana nampiasàna azy fa tsy azo entina mody.
- Manasa ny fanamian’ny ankizy rehetra izay tsy mamerina ny tenue ara-potoana ka izy irery ihany no manatanteraka izany ary mitady ny fomba rehetra ahavitàna azy ara-potoana.
### 3- Fanimbàna sy fanariana
Tsy olona tokana no mahazo tombon-tsoa amin’ny fananana ny fitaovana ampiasaina ato amin’ny fikambanana ka tokony ho hajaina sy harovana izany mba tsy ho simba.
- Manolo ny vidin’ny fitaovana izay manimba na mahavery izany.
### 4- Fametrahana ny fitaovana
Mametraka lamina ny Vaomieran’ny Fitaovana ka amin’ny toerana izay tapahan’izy ireo no ametrahana izany mandra-pisian’ny toerana voatokana hametrahana azy ao am-piangonana.
### 5- Fanasàna ny fanamiana
Ny mpikambana rehetra dia samy mandray anjara amin’ny fampandehanana ny raharaha ka anisan’izany ny fanasàna ny « tenue ». Noho izany :
- Mizara vondrona (groupe) maromaro ny fikambanana ka isakin’io vondrona io dia tsy maintsy manasa fanamiana.
- Ny « groupe » izay tsy mahavita ny anjara asany dia manasa « tenue » in-droa.
### 6- Fipasohana
Fianarana ny ato anatin’ny fikambanana ka mila mahay mandamina ny rehetra. Anisan’ny zavatra tsotra anefa dia tsara ny fananana fitafy madio sy milamina ka noho izany dia tapaka fa ny fanamiana iraisana rehetra dia zaraina mialoha ka samy mipasoka ny azy ny rehetra.
- Tsy mahazo manatanteraka ny asa fitoriana fa kosa manao ny anjara asa izay anirahana azy (mandefa feon-kira, mitondra ny fitaovana mandritra ny fivoahana…) raha toa ka tsy mahavoapasoka ny akanjo iraisana.
- Raha tsy voazara alohan’ny fotoana anefa izany dia ny Vaomieran’ny Fitaovana no mitady sy manao ny fomba rehetra ahavitany izany.
! Ny tsy fanarahana ireo rehetra ireo dia mampiakatra birao avy hatrany !'''),
    SectionReglement(
      'Vaomieran’ny Fifandraisana (Communication)',
      '''
Anisan’ny lalana iray irosoan’ny fikambanana ny fifandraisana na communication ka mila mipetraka tsara ny paika rehetra.
## I- Ireto avy no tokony atao raha vao « communication » no resaka
1- Tsy maintsy mi-s’abonner amin’ny page KTKFA na page hafa an’ny KTKFA ny mpikambana rehetra ka dia mi-réagir amin’ny publication izay alefan’ny tompon’andraikitra.
2- Tsy maintsy miditra « groupe de discussion » dia manisy réaction fa tsy manao vu fotsiny.
3- Manaraka ny instructions rehetra omen’ny tompon’andraikitra, izany hoe ny Vaomieran’ny Fifandraisana indrindra, alohan’ny sehatra rehetra (ohatra : fanovana photo de profil, fangatahana hira amin’ny radio…).
4- Tsy maintsy miera na milaza mialoha raha ho tara na tsy tonga ka amin’ny Vaomieran’ny Fifandraisana no voalohany itenenana izany.
5- Tsy maintsy lazaina amin’ny Vaomieran’ny Fifandraisana ny vaovao rehetra na évènement izay azontsika avy any ambadika na ato anatiny ka izy ireo no mampita sy milaza izany amin’ny Birao sy ny mpikambana rehetra.
6- Raha misy manana olana dia mila miresaka ka manatona.
7- Fametrahana « Boîte à idée » mba hahafahana mampandroso ny fikambanana.
### Ho an’ny Vaomieran’ny Fifandraisana manokana
- Tsy maintsy lazaina eo imason’ny mpikambana ireo rehetra tara na tsy ho tonga ka nandefa fialan-tsiny mialohan’ny fotoana (hatao alohan’ny fotoana izany).
- Tsy maintsy manana compte Instagram, TikTok ary groupe WhatsApp.
## II- Ireto kosa ny tsy tokony ho atao
1- Tsy tokony mandefa zavatra hafa ankoatran’ny fiainan’ny fikambanana rehefa ao anaty page na groupe de discussion.
2- Tsy tokony mitabataba fa manaraka lamina avy amin’ny tompon’andraikitra.
3- Tsy mahazo mikitika finday.
4- Tsy azo atao ny manao serasera tsy maontina (tsy mivazavaza, tsy miteny ratsy, mahay manaja Ray aman-dreny).
5- Ny fitafiana tsy maontina dia tena tsy azo hatao ato anatin’ny fikambanana.
! Ny tsy fanarahana ireo dia mahatonga ny mpikambana ho voasazy ka miantoka crédit 5 000 Ar ho an’ny Vaomieran’ny Fifandraisana.
! Ny fitohizan’ny tsy fanarahana ny lalàna dia mampiakatra birao avy hatrany.''',
    ),
    SectionReglement('Vaomieran’ny Hira sy Zava-kanto', '''
Amin’ny maha mpitory an-kira ny fikambanana, ary mba hisian’ny fampiakarana ny « niveau » ny tanora amin’ny lafiny hira, dia natao izao lamina manaraka izao mba ho harahin’ny mpikambana rehetra :
## I- Fandraisana mpikambana vaovao
Notapahana fa isaky ny telo volana no handraisana mpikambana vaovao ka ireto no daty hanaovana izany :
- Mois de février
- Mois de mai
- Mois d’août
- Mois de novembre
## II- Fifanajàna
### 1- Fanajàna ny chef sy ny mpampianatra hira amin’ny fotoana rehetra
Ny mitabataba, mikitika finday, mamalivaly… dia noraisina ho tsy fanajàna ny mpitarika ka tsy azo atao izany mandritra ny fotoana rehetra satria mahavoasazy raha toa ka tonga hatrany amin’ny fampitandremana fahatelo.
! Sazy : mitarika répétition (raha tsy manatanteraka an’izany dia miakatra birao avy hatrany).
### 2- Fanoherana VH
Mila miteny am-panajàna sy am-pahatsorana isika na miantso mangingina raha misy hevitra tiana ambara ka manitsy fa tsy mi-critique betement, izany hoe afaka atao ny manao critique constructive fa ivelan’ny fampianarana.
Ny ankoatr’izay dia miteraka fanasaziana.
! Sazy : mitarika répétition (raha tsy manatanteraka an’izany dia miakatra birao avy hatrany).
## III- Hira sy feon-kira ary raki-tsary
Ny Vaomieran’ny Hira dia tompon’andraikitra voalohany raha vao hira sy mozika no resahana ka noho izany dia tsy mangataka alalana izy ireo raha ireto manaraka ireto no resahina :
- Fametrahana micro.
- Fanatsaràna ny prise sy clip.
- Fanendrena ny olona hanao solo na duo…
Ary koa :
- Tsy mahazo manao prise ny tsy mahavoafehy ny hira izay ho raisina feo fa ny clip kosa dia afaka ataony ihany.
- Isaky ny misy prise ho hatao na tournage dia mampandre mialoha ny Vaomieran’ny Hira ka raha misy ny tsy fahafahan’ny tena dia tsy mijanona ny fanatanterahana izany. Manana zo kosa ny tsirairay hiteny amin’ny birao raha toa ka tonga nanatrika izany nefa tsy noraisina na nesorina ny feony.
- Tsy maintsy manana ny fitaovana takiana sy ilaina aminy ny tsirairay isaky ny alohan’ny 26 Jona ka hatao fitaovan’ny KTKFA izany.
- Tsy azo avoaka ny clip na hira na playback raha tsy nahazo alalana amin’ny VH.
- Anisan’ny fitaovana kely nefa manan-danja ny partition na ny tonon-kira ka mahavoasazy ny tsy fanajàna na fanimbàna izany.
! Sazy : manao photocopie 20 partitions (raha tsy manatanteraka an’izany dia miakatra birao avy hatrany).
## IV- Fitaovana
Ny VH no misafidy sy manendry ny tenues mifanaraka amin’ny hira hatao fa ny Vaomieran’ny Fitaovana kosa no miandraikitra ny famoahana sy fikojakojàna izany.
Ireto avy ny tenues sy fitaovana tsy maintsy ananantsika mandra-pahatongan’ny isaky ny 26 Jona :
### Lehilahy
- Chemise unie
- Chemise fotsy
- Chemise fleurie
- Chemise imprimée
- Chemise mainty
- Tee-shirt fotsy
- Tee-shirt mainty
- Pantalon fotsy
- Pantalon mainty jean
- Pantalon mainty velondrirany
- Pantalon jean manga
- Kappa gasy
- Mocassin mainty
- Micro de qualité
### Vehivavy
- Robe unie mivelatra eo @ genoux
- Robe fleurie lava
- Chemise fotsy
- Jupe mainty
- Tee-shirt fotsy unie
- Tee-shirt mainty unie
- Robe fotsy
- Robe mainty
- Chemise unie
- Jupe jean manga
- Kappa gasy
- Kappa mihaja
- Talon mainty
- Micro
! Ireo rehetra ireo dia tsy tenaina fa mba arovana sy koloina tsara !'''),
    SectionReglement('Vaomieran’ny Fitanterana (Transport)', '''
1- Ny KTKFA rehetra dia tsy maintsy mandray anjara amin’ny fandoavana frais na ny mandeha na ny tsy mandeha eny, fa na ny birao koa aza.
2- Tsy miandry ny olona tara mihoatra ny 10 minitra ny transport, ka raha tara ianao nefa tsy nandefa fialan-tsiny dia mandoa ny frais-nao mandroso sy miverina ianao no sady mandray anjara amin’ny frais izay niraisana. Raha nandefa fialan-tsiny kosa dia tsy miandry ny transport ka miantoka ny frais-nao ihany ianao.
3- Tsy maintsy hampiomanina mialoha ny tsirairay raha toa ka hisy fivoahana, izany hoe herinandro mialoha farafahatarany, ka manana zo hanaitra ny vaomiera voakasik’izany ny Vaomieran’ny Transport.
4- Isaky ny Alakamisy alohan’ny hivoahana no farany fandoavana ny frais na cotisation, fa raha misy kosa ny antony tsy hatratraranao izany ka nolazainao mialoha ny tompon’andraikitra dia ny Asabotsin’iny no tsy maintsy handoavanao azy.
5- Ho an’izay tsy manana frais ka voatery miala amin’ny caisse dia mamerina ny 50 % n’izany izy amin’ny fotoana izay nifanarahany tamin’ny vaomiera na birao.
6- Tsy maintsy mivavaka alohan’ny hiaingana sy rehefa tonga.
7- Rehefa ao anaty fiara dia iainana ny maha-Kristiana : FITENY, FIHETSIKA, FIJERY, FITAFY.
8- Raha vao transport ny resaka dia ny vaomiera voakasik’izany no mandamina ; fa kosa raha misy soso-kevitra dia manatona moramora anay ka mandroso izany am-pahatsorana sy am-pahendrena.
9- Aleo tsy mihira toy izay tsy miomana am-panahy ka mivavaka.
! Ny tsy fanarahana ireo rehetra ireo dia mampiakatra birao avy hatrany !'''),
    SectionReglement(
      'Lalana fanampiny',
      '''
- Tsy maintsy mampilaza mialoha rehefa tara na tsy ho avy, fa raha tsy izany dia voasazy.
! Sazy : mamafa fiangonana sy manasa tenue.
- Ny fahatarana misy fampilazana aloha miverina in-droa mifanesy dia mahavoasazy ihany koa.
! Sazy : manadio fiangonana, tsy manao ny évènement alahady fa tsy maintsy manatrika.
- Ny tsy fahatongavana arahina fialan-tsiny sy fampilazana mazava in-droa mifanesy dia mahavoasazy.
! Sazy : manasa tenue.
- Ny tsy fahatongavana tsy nahazoana fialan-tsiny kosa dia mahavoasazy ihany koa.
! Sazy : manadio fiangonana, manasa tenue, tsy mihira.
### Tsy azo atao
- Ny manao fitafy tsy mendrika (jupe fohy kely, kavina lava, akanjo maneho tratra sy lamosina ary fe, short, mampiseho sandry…).
- Ny lehilahy manalava sy mandoko volo ary mandoaka sofina.
- Ny vehivavy manao kavina lava be mihoatra ny tokony ho izy.
! Ny minia manao ireo dia miteraka fampitandremana sy fandroahana avy hatrany !
## Fanovana ity fitsipika ity
Raha misy mikasa hanavao na hanampy ity fitsipi-pifehezana ity dia miara-manapaka ny birao manontolo ka miverina mampivory ny mpikambana sy komity.
Ny Filohan’ny Fikambanana — Ny Mpitan-tsoratry ny Fikambanana — Ny Mpitondra fitandremana''',
    ),
  ],
);
