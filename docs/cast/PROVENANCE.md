# The cast: where everything comes from

Made by Claude (Anthropic) for this project on 27, 28 and 29 December 2026, with the scripts in `tools/cast/`.

## Bought, borrowed, copied

- **Bodies, face shapes, expression units, lash strips, skeleton and skin weights** start from MakeHuman's asset library,
  <https://github.com/makehumancommunity/makehuman>, commit `a8bc2d54ff0ac92e78ff71431b1023eda42bf482`, released under CC0 1.0 (`LICENSE.ASSETS.md`).
  The 224 files that were read are listed below with their SHA-256.
- **Nothing else is taken from anywhere.** No photograph, scan, painting, film, game or person served as a likeness or a
  texture. The figures and pictures the game had before were looked at for clothing, colours and eye heights, and none of
  their meshes or pictures is contained in these files.

## Made here

- Faces: MakeHuman's controls set by hand, person by person (`people.py`). They are nobody.
- Skin, single hairs, irises, weaves, checks, prints and tied dots: drawn by code (`skin.py`, `head.py`, `fabric.py`).
- Clothes: cut as flat pieces and draped with the cloth solver of Blender 5.3.1 (`tailor.py`, `wardrobe.py`). The seated
  child's trousers are shaped directly on her (`cut_trousers` in `assemble.py`).
- Hair, beards, pagris, shoes, stick, glasses, bangles, buttons, the small shirt: built by code (`head.py`, `assemble.py`, `moves.py`).
- Movements: set key by key in `moves.py`. No motion capture and no video reference.
- `assets/cast/light/*.glb`: the same people with a fifth of the triangles, five surfaces and no pores, for browsers, telephones
  and crowds (`lighten.py`). What was left out is worked into the colour of the corners.
- `assets/cast/source/*.blend` hold the family, the neighbour and the reader with skeleton, weights, face shapes and actions, for
  editing by hand. For the others `assemble.py` writes the same file into OUT/source.

## To make them again

```
pip install bpy==5.3.1 numpy scipy pillow cairocffi
export MH_DATA=/path/to/makehuman/makehuman/data
cd tools/cast
python3 wardrobe.py WEAR mother father grandfather sister neighbour reader keeper lampman noor grandfather_sat sister_sat carter_sat
ALL="mother father grandfather sister neighbour reader keeper lampman baldev runner dyer carter sakina shanti bimla naseem leela devki masi farida noor"
python3 skin.py PICTURES $ALL
python3 fabric.py PICTURES && python3 -c "import head; head.pictures('PICTURES')"
FIGURES="mother father grandfather sister neighbour reader keeper lampman baldev runner dyer sakina shanti bimla naseem leela devki masi farida noor grandfather_sat sister_sat carter_sat"
python3 assemble.py WEAR PICTURES OUT $FIGURES
python3 lighten.py OUT/source LIGHT $FIGURES
python3 publish.py PICTURES OUT LIGHT   # then import in Godot, and run it once more
```

Whoever is not named for `wardrobe.py` wears what was draped on somebody of the same build (`FITS` in `people.py`), in other cloth and dyes.
The cloth solver is not exactly repeatable between machines: folds will differ in detail.

The seated sister’s exported tunic needed a correction at the left cuff. After publishing, run
`python3 tools/seated_sleeve.py` from the project root. This rebinds nine vertices where the
sleeve touched the skirt (five on the tunic of `7204fe8`). The editable Blender file retains the original fit.

## Files made

| File | SHA-256 |
|---|---|
| `assets/cast/baldev.glb` | `b98d7b5bfe4ab40a066caa7c1045ea035b42021684ff093ffa448003abb5ab73` |
| `assets/cast/bimla.glb` | `c1f4f24cad64970a159d8b86ee514fe85f4eda28855cbe1e7472039b33c6f5b1` |
| `assets/cast/carter_sat.glb` | `cb9d917b2b4172ffd62c1658b79ccc28f756de542abfb106cf18fc3ccd678062` |
| `assets/cast/devki.glb` | `517d1c7ce10672aa29e714c899004037679c378319da68f0e55869f5f9a915f7` |
| `assets/cast/dyer.glb` | `c3a4f4fa439598f3536b58031202c1fe8b459ee83728b36904cce49a859dc621` |
| `assets/cast/farida.glb` | `256fe1439efbf3a67cd4a5fdc839e79dd29a95494287f7abb1f7e5f3c98ed2bf` |
| `assets/cast/father.glb` | `f73be8d918c15ad41d9547f7124ba0a4239cda68fd38b0606f787a057b7b3fbf` |
| `assets/cast/grandfather.glb` | `e84d420971432fed2b367a0d8df0593cb97977760e862bfe6935e24b81d29e51` |
| `assets/cast/grandfather_sat.glb` | `49513ebc89ae6c98b2b8f7ffa4ad7483b4160bc3b2dafc72023613c3416c56fe` |
| `assets/cast/keeper.glb` | `76624b3d562345e8ce9d239cea7468272982fe288acb065e57610594d1642827` |
| `assets/cast/lampman.glb` | `bb8b0959f35f971761cbbc64ecd63e83cd321ecc84f4d36313f37730d8f25f98` |
| `assets/cast/leela.glb` | `c0d2fbb3d6659c92e7bda10eb7a45ca07b3e38771f9b4206626649a02b3e236b` |
| `assets/cast/light/baldev.glb` | `feede436a49bb2b79ab9299a8806c37eda0aa8789d3e7a3f6930700ce616ca87` |
| `assets/cast/light/bimla.glb` | `5ead72109d82dfc1f79c888972226daa094a3a1716a2d8f1518158db5e02cfe0` |
| `assets/cast/light/carter_sat.glb` | `8cf14a8cdcf849647679c2dbb87173ff27d78fbb0cd60a814ca7a50c8ff664b5` |
| `assets/cast/light/devki.glb` | `b5b5818f2f3f788b329d79f4c98759af799a3942498730a2e1ee4858d87d8f47` |
| `assets/cast/light/dyer.glb` | `469adf958085c970051af0362ac9f33b4589aed03def4966f306d51f24220734` |
| `assets/cast/light/farida.glb` | `870e2fb9f531182fe2831f85990da1c84afd7b62211cf3fdd742644c7a9a6ebc` |
| `assets/cast/light/father.glb` | `2087c0090b74b696f262f18646e2c77226b68a918dfd5ce881f15dca32f89caf` |
| `assets/cast/light/grandfather.glb` | `c3aacfe941c9ea585200a23fc77272648fc960099745539ab6f55496789b65a4` |
| `assets/cast/light/grandfather_sat.glb` | `a103a996502fdc48e2aa7fcff2bfbe2deaf7caba9bf81b29d64dad3ba899a381` |
| `assets/cast/light/keeper.glb` | `4ca4353be1692be70309ea21071f0fbf50f969256135a5368420ef703041e010` |
| `assets/cast/light/lampman.glb` | `2285f335533cd4c42458280a29f40e34e906d2c6d8c42d4572b861fabaf49996` |
| `assets/cast/light/leela.glb` | `50caea261d6055489199971c2b0ce659eab2c897e33425c8af134f800961a9a1` |
| `assets/cast/light/masi.glb` | `e1a9201de6dc82f331ebb5059a1b0f6ea7bbf3934535ce129bdab0f710a42661` |
| `assets/cast/light/mother.glb` | `885c8fea3f5630698e5e1e6ee7fbad672dee979c4e7241d819e6b751b2364d23` |
| `assets/cast/light/naseem.glb` | `5dc93de0576d1809deab4d6dd6d9ff003c6c0e82c2f4fa408be0357b387fd6c4` |
| `assets/cast/light/neighbour.glb` | `77d539595e1577c80990550675db3a8aea907e08f03596ad3a858b55520de811` |
| `assets/cast/light/noor.glb` | `af762cdc4379ef09047f5e2fb1cf06aebaf572dd50c792d1a3c1397bbc358e62` |
| `assets/cast/light/reader.glb` | `ee172cb4c5d8e65529e65871be5874adadf99262523b83e55a8078795245e837` |
| `assets/cast/light/runner.glb` | `25d877cb5512f419a91d9e2547ed9e663fa24f3d36d207b49ee0dd593da62c3c` |
| `assets/cast/light/sakina.glb` | `88881aeb1535bd077ad0350d672f7fc7eea73ea8e95544c9cb3eea9e26d7bb68` |
| `assets/cast/light/shanti.glb` | `12a374eb7c5dd27e4495113e999daf909c5761547a93b5343b49046398033a19` |
| `assets/cast/light/sister.glb` | `25d898b2b9fd7da98983fa0d35e7f9a6ccfe956ac6c04965ff0551c02c583067` |
| `assets/cast/light/sister_sat.glb` | `ed4fca0c112cb419e695195985e406161609d5d0d3a27e1765455ea256461401` |
| `assets/cast/masi.glb` | `9391ec280a0e832ffa854b82357f3327dd0080b332b07ee5c32dd050662a0c3a` |
| `assets/cast/mother.glb` | `d68b0c4fb8d89ab12ef27172008b8ebd696052b6115b1df06492c8c9a847d420` |
| `assets/cast/naseem.glb` | `89db7a7cb8e9e27dd2eb55540c6aebdb1af1e586a54001d578f3eae84459a284` |
| `assets/cast/neighbour.glb` | `c929654a9afc120f2b060470dd10275da73f3ff74df6f956f8786b9d7b5bd912` |
| `assets/cast/noor.glb` | `fd3d3eccfd496aa4f4399a0611ef75a2f3ecd889898f461b2045fb62666acda2` |
| `assets/cast/reader.glb` | `b1e92e14c456a55e4a2b0d685e25b6c6f247ea20387cb9adef8d3dcd16be3795` |
| `assets/cast/runner.glb` | `f3bdf525ac34778bd8cd5279d424d0d254759954f503a5dedfd60c0e15fa5972` |
| `assets/cast/sakina.glb` | `02105308e742ad1d35a958a326656aab6c4a3725c86e88a15b0b306c7479d8ce` |
| `assets/cast/shanti.glb` | `bded48f13e3a542bbd2404db16130ab268792c501e594beea647d81ece355850` |
| `assets/cast/sister.glb` | `0eab47a1981b7868bee43d6c9f8c80f34590295e2a2f0812e95c48c5f12e3d04` |
| `assets/cast/sister_sat.glb` | `59e48565495305aa267bf28232cd538297c4d67f23f2d3227e16ce08e0861f45` |
| `assets/cast/source/father.blend` | `020e6c26a9fc0710685815657c43c47cdc1a870bb43dac5b4eb4768564e4af88` |
| `assets/cast/source/grandfather.blend` | `9474ca527fe9d7bf315b0e1f4dd1f1b71c90b5f3f57a17e3e17680d29131be09` |
| `assets/cast/source/grandfather_sat.blend` | `449db6975521d697ca99e71a3626dca0d5aed0c54a4268aa68d19e9447d2ce71` |
| `assets/cast/source/mother.blend` | `b7c5c66e13af5ec6d899f9ff1ffb220e71c25c7b66f7d342e1e97314ff003f23` |
| `assets/cast/source/neighbour.blend` | `f917c2b8f99ee75e7c0d9268e467e01e9bdff61a4bc181a170283995d427a450` |
| `assets/cast/source/reader.blend` | `8f1276f7046ce49428295f2f3fb11084c2089e6ca108e76a910e3dee324a878b` |
| `assets/cast/source/sister.blend` | `ae335951a2c462bcde122d89cd7bf8683310aab95ab0c46de8b9b2cec86311fe` |
| `assets/cast/source/sister_sat.blend` | `5441f8aa88a8fbb58ddefe4fb40f3e98afa8fc3aa8b03b9e699f2eb9dbb52dbd` |
| `assets/cast/textures/baldev_skin.webp` | `f2d1e936b45a234f04fad70ed811c35e2222a5bdbadcc97ec9c4eda136629a12` |
| `assets/cast/textures/baldev_skin_normal.webp` | `b83aa9d0425eff75c3174c77c98c42a49c60598c26461244a000bcd9990e1693` |
| `assets/cast/textures/baldev_skin_orm.webp` | `edc3c067a505c7006863558006b8e7580f57bac9e824666f3b07a3f7b55a38b8` |
| `assets/cast/textures/bimla_skin.webp` | `5ac2dcb9d23fd09ee849f9a2b5c5f57af74030c7b4c13f7a451e5dfbc3cc2e8f` |
| `assets/cast/textures/bimla_skin_normal.webp` | `e3f7da739f9a69971a83cd1fa349bff1b62dce2612edb1187d6bcf442d97eab8` |
| `assets/cast/textures/bimla_skin_orm.webp` | `243a316deb600a8bd2f29df13efd8ff8cdb55e7bcbf1e912670928a92011136a` |
| `assets/cast/textures/bud.webp` | `231d5d633f141805b6463cb57ff8b8f447289f065447d1499004b4e96f65c8f6` |
| `assets/cast/textures/carter_skin.webp` | `47490884d789762f8c872018467622c878ee49a98055e483ad0f0363e9d4505b` |
| `assets/cast/textures/carter_skin_normal.webp` | `8914075849ff13a12d6ff1cc5004957664be20795da160d4118e8ccae791bd5e` |
| `assets/cast/textures/carter_skin_orm.webp` | `42cd707fb9bcf0a8223694d25869d4b1ed0de75321e2555da0840286a8caa173` |
| `assets/cast/textures/check.webp` | `6242326b67e862ab9e49796a3513a2a99e90a2ef6c569b294d8d62cccf3f24e4` |
| `assets/cast/textures/comb.webp` | `cb3cf72c19737269c4eda323702cf7dbef8bd9c88852f74b181b3507c9051eb3` |
| `assets/cast/textures/comb_normal.webp` | `e4d9abf8b599aff8aebd757e650558357ac1126c42d9cda0c9ca021ef242e034` |
| `assets/cast/textures/devki_skin.webp` | `35d56478e5e45c0e5f660184f224eaeb446a55a305f5764b062aaec7047827d8` |
| `assets/cast/textures/devki_skin_normal.webp` | `9c99f1109c65904cf503e52bbcfc104dccb273aebe58d3e696194d23802b8072` |
| `assets/cast/textures/devki_skin_orm.webp` | `e6cadfe6e9cd7627f940aa9af30fb7fbbd45acd9c446bfba3c8cb90d46426ba1` |
| `assets/cast/textures/dots.webp` | `610ca21c5e18d0e44940b75dc0ff73984e299bc6640e5de5ad5aa54b9b15378d` |
| `assets/cast/textures/dyer_skin.webp` | `4c0fd0b4d91b19f11cd155760eab6d9451e0219d32349f4ece91ef797beb5d24` |
| `assets/cast/textures/dyer_skin_normal.webp` | `4ce2d6b08773444ff9de4aae838d80e61eb08a7b9c4ae97de73fc46b740c594d` |
| `assets/cast/textures/dyer_skin_orm.webp` | `694abe8609d5ecdb176372afefd276d74d4e4dddbf7d0402dc20c53aa63335d1` |
| `assets/cast/textures/eye.webp` | `7329d3c88e6781d94c1be438bcc28fda34bac7cd1ca41f1be75728bfab961057` |
| `assets/cast/textures/farida_skin.webp` | `c398a3ab0d04ffd273d7f5e0ae9219d0856f086628c1f88f6bf20c9fd70deba1` |
| `assets/cast/textures/farida_skin_normal.webp` | `d25c4832b2dbc005b0a609cc76cacc53b505119913e3984610d1d22917128093` |
| `assets/cast/textures/farida_skin_orm.webp` | `af4589b510e6bb8d5d1d2be8058e95c132c316b55ef31906977d27b8559c296d` |
| `assets/cast/textures/father_skin.webp` | `dc1f3d16ca5da0555163cf962f85a54fe2d82bb1ef312dfa2fc1ab90231b03fe` |
| `assets/cast/textures/father_skin_normal.webp` | `e59b82e602549c5ab0a5f34ada9ab7721fe384416441b182fe1fd05ce4a97215` |
| `assets/cast/textures/father_skin_orm.webp` | `380c243dfa9ed1b262b5d19063f59d96894956aca39f2a62b3f7785f873dd441` |
| `assets/cast/textures/grain_normal.webp` | `afb58ee60fdaab00d534c1f55e5d245208019117ae246379384e323e19131baf` |
| `assets/cast/textures/grandfather_skin.webp` | `1cd861fa0e056a5a8153805c87319783eb889d5d4677b52a08ed490dc8410184` |
| `assets/cast/textures/grandfather_skin_normal.webp` | `e055628f92164096071a024073dc40260bb5c1e93957a8e3824de369b02a860a` |
| `assets/cast/textures/grandfather_skin_orm.webp` | `51ebc62094e3c9db653e9c7866c535ca6f0b11019b9306b59cd85e69fa19c6a6` |
| `assets/cast/textures/hair.webp` | `e9339d0b2bce40ba1335189d491ebfb1fa78dbad818ccca4a8fe99a4dc4b84fd` |
| `assets/cast/textures/keeper_skin.webp` | `e87b3c4d509863fec64266eb0a3feaea037b32f72baf8f7b5448f5160649aa8d` |
| `assets/cast/textures/keeper_skin_normal.webp` | `9b27f756688831869c7f0f1bcd0885ae83d6e76808a71d23d751bab9217d4548` |
| `assets/cast/textures/keeper_skin_orm.webp` | `0d21e459c9212057db5a2fe18c7c3607dc3d6cc22dc75f2420ed26ba74d1c394` |
| `assets/cast/textures/khaddar.webp` | `bf5499472a485511230161924f1acc8114abaae01fb8779ccdeb4b24048ad618` |
| `assets/cast/textures/khaddar_normal.webp` | `84351a5745bb94fef6169c18729c4cf873909a9e2e7acb18f2eed2e8ca109d2a` |
| `assets/cast/textures/lampman_skin.webp` | `ac100b773b8e3821ef0e7ae5967dfb0e4e727d11c45201786e6a70b5a13b6046` |
| `assets/cast/textures/lampman_skin_normal.webp` | `be1ea86da545cc89662b02b9322a5d5fa463b002b70554d0e8db8b8365d28aec` |
| `assets/cast/textures/lampman_skin_orm.webp` | `9707a01f73ea361c2f2d308bd9feef936a66ba3c9fd4dc99364bd4d2999fde23` |
| `assets/cast/textures/lash.webp` | `6090e437f77c3c4cf2d5526f421569a191dfcb23910d6df61c61800391bcb092` |
| `assets/cast/textures/leela_skin.webp` | `c42684643ae011e8a47521338bd35daceac4c8f050c587dacba63ccfedf354eb` |
| `assets/cast/textures/leela_skin_normal.webp` | `d56b7326554346cb12ae63859e4c1a0e4531a11733bdf7eb6ab2d1330453ec30` |
| `assets/cast/textures/leela_skin_orm.webp` | `98e68a05c31774c28cfa08831de76351e1d0edc2d7c301eba293fae9d4452c43` |
| `assets/cast/textures/masi_skin.webp` | `4e96e54efa2c0bf0fe3ed8e26206b3195f1e1b5daadc235e6e0ef62fc08a8ece` |
| `assets/cast/textures/masi_skin_normal.webp` | `08bc6cbc57ef8846d9d2a922822f5cab365e1e2cc8e5a0c5b4c8fcd689eee279` |
| `assets/cast/textures/masi_skin_orm.webp` | `5a7043066c93b72a94082265c7e4cc605d1bf3031aa281005b30ada585167f8c` |
| `assets/cast/textures/mother_skin.webp` | `54070a0e04c38138873eb0ca389f379dafe5da873a3a043aa7549a4810b43deb` |
| `assets/cast/textures/mother_skin_normal.webp` | `9f00442a76120cf042ec03a466d9e1e7f0a4658f6e508e4f675d69ee873e232b` |
| `assets/cast/textures/mother_skin_orm.webp` | `fc7e4f007ae2847eaad13d68301c460f3a391c77a683d777052a703a7ac82540` |
| `assets/cast/textures/mulmul.webp` | `6a4ac3685d78f7351aae04c64fd7e533e84050f097db822fc14590acefa1b4a7` |
| `assets/cast/textures/naseem_skin.webp` | `4f82f74a06235a8c1a72e73885b7e5a73a8963ca82651ae924fa0c429b11f8df` |
| `assets/cast/textures/naseem_skin_normal.webp` | `21fa24dff95224be844bb0782dea71f6f2f4a3a1797b8f236f9c18bda0577216` |
| `assets/cast/textures/naseem_skin_orm.webp` | `7d60de93c97d9af399576b66cabc757945c27fc8cbb2fe168af092ea93fe72db` |
| `assets/cast/textures/neighbour_skin.webp` | `d4d5c88bbe4e6dad21e5dcce76a6f532b2e8113bf575718eaa8b25580aba66e0` |
| `assets/cast/textures/neighbour_skin_normal.webp` | `99978d551cf32917a9be0db540395a1618eb2a559295554df68cf434384d9d5e` |
| `assets/cast/textures/neighbour_skin_orm.webp` | `887945d899615591f27e29d1bf59e5b841f12c46c1295681f0bd851131d1242d` |
| `assets/cast/textures/noor_skin.webp` | `8b1a1279d9d03860f56e2e0c21b56d986bfef9430027536b21b97842161cbae6` |
| `assets/cast/textures/noor_skin_normal.webp` | `9b79b949adb5831d2f1d2ade7e198690ac4e9ab48866ff2c64c60310c29f80cd` |
| `assets/cast/textures/noor_skin_orm.webp` | `d9c9c2cfc3981197ab780bc0e8b3ee3033a263294152eb454614aa84b41438e7` |
| `assets/cast/textures/reader_skin.webp` | `cd48e4858af2ae5a7c15a26dadd1ff6d3b2c912b9b29f07623c601eb28b0d2f8` |
| `assets/cast/textures/reader_skin_normal.webp` | `8018e2518050a87f9e9a0665a25e2fdc18950983a823f2952ac7e14746708d6a` |
| `assets/cast/textures/reader_skin_orm.webp` | `23a61116b1b549782d6a3c2751f6d7f412237606f1dc01ad6167a151ea4678e9` |
| `assets/cast/textures/rib.webp` | `e161fa5b6bd8dee0fdc4fdee181b5125418c5d2bb6dc473f954ef3c71512af96` |
| `assets/cast/textures/runner_skin.webp` | `9dfe15e9dea79a02afd9015cc8e60f5f11eaa394e08ec3292fe3bd7424ccea39` |
| `assets/cast/textures/runner_skin_normal.webp` | `6ccaf2169d6ff53ac130d53ea13912230e25029f120e4ec70c5a8d33db6dbcac` |
| `assets/cast/textures/runner_skin_orm.webp` | `f5492734ee97da6ed810b6cedaf62dd306830434bc6abe84b4a9c8cb220c23f6` |
| `assets/cast/textures/sakina_skin.webp` | `38f299f832e08398f97eb2d5e25118cafe8bf39cb37966ee83b5736bb3189085` |
| `assets/cast/textures/sakina_skin_normal.webp` | `3e136983fd730e5faf4e294cc18063b83df316e7227a1e658fca55f89d05e90e` |
| `assets/cast/textures/sakina_skin_orm.webp` | `eca286a840f93dfa7baa9b65881e36a4d4973879064f59d657b39d85660e2fa8` |
| `assets/cast/textures/shanti_skin.webp` | `17f41e51a52392a243c7fee00574e81fc0fe71d78ff974061bdfbcb75e3146f0` |
| `assets/cast/textures/shanti_skin_normal.webp` | `7e799d296cfc7baa39c871e983354d6cef800b0ac4b8ceb9c2a25d37672edc76` |
| `assets/cast/textures/shanti_skin_orm.webp` | `3df1a42847240d8574593985339a3da15621e43007a34249f335476dbc526714` |
| `assets/cast/textures/sister_skin.webp` | `2bfefd4e797c9021904ab5e5911330b134f98bbf60411513a5708f25ca48f217` |
| `assets/cast/textures/sister_skin_normal.webp` | `d991de1dec7abd053c102a5491f4759d8b24559be3464ad52c74c8305c058e09` |
| `assets/cast/textures/sister_skin_orm.webp` | `86aeb0645b10e766ea6a5570f37ba498d111e56fa3bc043b987911d2f070f0fb` |
| `assets/cast/textures/sprig.webp` | `28c50def21304f2bbd8f2c2634b3ba3a381d56d265b356ed8d3eb911547d2f55` |
| `assets/cast/textures/stripe.webp` | `9a6d1ec612ae1de5dcfb0bba9cd43f3e2ab17794f53828250a39805332fcd5f7` |
| `assets/cast/textures/vine.webp` | `ff57eebd22a709e9d8f2db44c7d1cb0ae68ca135942dc017f66cc0ad23b6ea25` |

## MakeHuman files read

| File under `makehuman/data` | SHA-256 |
|---|---|
| `3dobjs/base.obj` | `8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c` |
| `rigs/default.mhskel` | `99f179bce0aa850b45d4191a1d0d234c5851f881c057439470ded3bddf729a24` |
| `rigs/default_weights.mhw` | `0f3641d651ae3d00ad6b4ccee43142edb109d3bd909d27d9e4139ef1beed8625` |
| `targets/cheek/l-cheek-bones-decr.target` | `0da776725aabc2cbc602d805e50d0dfbc98b0519a0d65f21b7e6f133562e56f9` |
| `targets/cheek/l-cheek-bones-incr.target` | `244ffa39d2d2db94ff15130719346b4cae2236bf2a309c5682eac352da06be50` |
| `targets/cheek/l-cheek-inner-decr.target` | `db665941e27c700ca6ccb514efcdf108d4100efcae6e68b0abf3f95333924dd1` |
| `targets/cheek/l-cheek-trans-down.target` | `66210ebfcb05056429dcce2c34ee366be25e316ea5c26bf4813b87e6d3b9f974` |
| `targets/cheek/l-cheek-trans-up.target` | `a538a79637616b18f0ba6b0ec749d7b8548791fcb0f9352b37fa82ef4840df39` |
| `targets/cheek/l-cheek-volume-decr.target` | `527d19395f33c02caf3b32254e78702156cdf63c17e4c0e3dd79cca004fa27be` |
| `targets/cheek/l-cheek-volume-incr.target` | `edb0bf9389aa7fd00f9d735603729b687b3899e9a6df0934ca14aa4d44574e27` |
| `targets/cheek/r-cheek-bones-decr.target` | `a336b46fe613d85763fb01ca79758039b15daef1930600e36dc420e799b683d4` |
| `targets/cheek/r-cheek-bones-incr.target` | `a393f67acce21568ab832091daadab267685d464492647cb0c4e8cb5af58c4c9` |
| `targets/cheek/r-cheek-inner-decr.target` | `931435368577ebb410f2179e7e1ed121f741e6ad18fd7eb92ec96c679db1608f` |
| `targets/cheek/r-cheek-trans-down.target` | `27921a4e0920e419f6848a4f08b29a29adc76ce3bae76a44fa5dc5fd1302cddc` |
| `targets/cheek/r-cheek-trans-up.target` | `c776254ff7fc00dc8cae1fb957605291042cbe1b30c519c2079a75a1ca409231` |
| `targets/cheek/r-cheek-volume-decr.target` | `3a356f2f6434ccefa633981dff1b7866ce1feb8427918f35f81b6adffa4599b5` |
| `targets/cheek/r-cheek-volume-incr.target` | `dfdde51eb34b3e2c70a4c0c9fe876339dd80ee6ec0fbb3f798e630af556f9695` |
| `targets/chin/chin-bones-decr.target` | `fc54c1572b2562b095e5a5e48882bab16c1b24e64b106b2d54e6be64ce20121c` |
| `targets/chin/chin-bones-incr.target` | `245b7a9506a10d5828531922ab2ec6da0e813f71bd995dae48c9a4dfad171a49` |
| `targets/chin/chin-cleft-incr.target` | `93f523e952d436094321a5ec8ea38bafcdbe272ada894d3dfa12de7bd4c717d5` |
| `targets/chin/chin-height-decr.target` | `acf83b5b7f2d6665f19d0d91205472878c23ab78b3f43d48420f75afe8e82818` |
| `targets/chin/chin-jaw-drop-incr.target` | `e145bddcf7007a8e4fc56f48202d445e6cf0b3a8f4705b082553f6ead314bbb9` |
| `targets/chin/chin-prominent-decr.target` | `071afc623e6feb38afa5dde7abca83710c062bf1281e30a51fa42a6fbacfc00e` |
| `targets/chin/chin-prominent-incr.target` | `d2493ca5f69aabeb8557d77a56c49cfcf2062ff90c0cad03073d87990d11448b` |
| `targets/chin/chin-triangle.target` | `bd4f02068b8ea3a35cbbdd38554246d686e3f0fbb3ba395f5432dbac76ed3df5` |
| `targets/chin/chin-width-decr.target` | `ac081bd1652c203fc8973f20988a868a423a49f1fe6449cb974727fd46c26af1` |
| `targets/chin/chin-width-incr.target` | `deef506bfe1883d9d4c38667332c9970785226566efbae4724fd3d60c02efcf4` |
| `targets/ears/l-ear-lobe-incr.target` | `e4bd014dbcf89fc32c095e7827ad72415e78a985e7a26757a95d78c0e8336298` |
| `targets/ears/l-ear-scale-incr.target` | `8112e638fb6ecc46569c527494f5b20acd0c5544d891dbf09c7876402eac384c` |
| `targets/ears/l-ear-wing-incr.target` | `0db8c028668131078eaa2d8e38b3062389626ffda0be4273f8e7c5ae68ef7b70` |
| `targets/ears/r-ear-lobe-incr.target` | `884b026675b3a4f387348f3c74ff7d5cc4d325a697be3bd25cf2bb2d8c2ed58f` |
| `targets/ears/r-ear-scale-incr.target` | `4fa34a2a4d7254fdb5ac514b85b755b8ed0d73ed21450778b2dcb64275a3619d` |
| `targets/ears/r-ear-wing-incr.target` | `392f18098b531cbf62c15ea68e647b918a9d88f730ac34c2a260bbe1a282ba4d` |
| `targets/expression/units/caucasian/eye-left-closure.target` | `e38cb77fd888de3d0d944efe6f3511bf3ca4076b0397fa7c840d8368f08205c2` |
| `targets/expression/units/caucasian/eye-left-opened-up.target` | `c379cbc9106315180fc5646ff8fd063268f47d2f564598606559d82a589c1310` |
| `targets/expression/units/caucasian/eye-left-slit.target` | `f2724e8d865211ded6022ba886ece6a47ca9bbb4d279f302f93329d3fa624d10` |
| `targets/expression/units/caucasian/eye-right-closure.target` | `58faf2c199272bfd87478ea122cdaa4b4b8669505be0d75f777c5471527b2b15` |
| `targets/expression/units/caucasian/eye-right-opened-up.target` | `1e342b3b0731d5cdbd5e223817303c0364782f0de52887cc3e414fdb451c184f` |
| `targets/expression/units/caucasian/eye-right-slit.target` | `713283452d24f0b68d9026e26fb3b3ee2e479dd33b31021926f94bf4e593d368` |
| `targets/expression/units/caucasian/eyebrows-left-down.target` | `89999e77f486dda420fde6d67ca7e32e885d80e816111e776ff292efe41b209d` |
| `targets/expression/units/caucasian/eyebrows-left-inner-up.target` | `2fa94d522d54bb33078c72ac111da75005b5b2bf495d647c6e9fd5b41245b287` |
| `targets/expression/units/caucasian/eyebrows-right-down.target` | `86f0d1440944fa4754d24c128f7d105f6a93dbd6ce9204be972bcb2ad5be4cec` |
| `targets/expression/units/caucasian/eyebrows-right-inner-up.target` | `c97c24303a308d042f353e00038f35bc15b0d253cbdc9213dbe50fb01809893c` |
| `targets/expression/units/caucasian/mouth-compression.target` | `b7abd0826708d7e4344559583edd0fc80e098b08b91f3e6d67d83b1eed20ccbe` |
| `targets/expression/units/caucasian/mouth-corner-puller.target` | `75ec1f2356c381aa44065f2b812daafae85c5a918843b978d04cf6d8bc79dbe4` |
| `targets/expression/units/caucasian/mouth-depression.target` | `906a614c24a63a126abeb28b2adbc84efb5f08b49d76fe8ce79fbd0ca9732f9f` |
| `targets/expression/units/caucasian/mouth-open.target` | `07377ba3a3eb1b92b00029908f896ea1f8cc50356789f54268d897f2e89c2843` |
| `targets/expression/units/caucasian/mouth-parling.target` | `2da1d3143b3fcf4193629fc5c26b015b8c505cc3258dc41ecd3e20d598b65ccb` |
| `targets/expression/units/caucasian/nose-compression.target` | `b676ac07df061d30b770889675b08368082bb9b4b97e22057b854b4c49618df2` |
| `targets/eyebrows/eyebrows-angle-up.target` | `a4b1ff8c5cd7df8d08bba55ccc5de773c120719c7f6c4791e78ade3651f1c2aa` |
| `targets/eyebrows/eyebrows-trans-down.target` | `38f7de378d535d51f2e50dc2568121a8769445f9a62423bd0a5e688c47ea3225` |
| `targets/eyebrows/eyebrows-trans-forward.target` | `b02d5416bf663e3b77d3ccb44348f735a3a046f5c7df7dd4160b88485a02e7bd` |
| `targets/eyebrows/eyebrows-trans-up.target` | `b685788eecc7629bda0b68a414b2277afbd8636fd7605b3acbd0dabc5d46abda` |
| `targets/eyes/l-eye-bag-decr.target` | `68a0cd34a6849c6614cbdd2fbb8aa6065ab3fbe7c01078277510e206fb8a6259` |
| `targets/eyes/l-eye-bag-incr.target` | `fd3fc50d640d510ffee64862bac239d81495e6f57eae1a5772375f4973ca04cb` |
| `targets/eyes/l-eye-corner2-down.target` | `16944395e9723983dd2d381a0c92d8a6fc4efafbfa2b027cd3dc50f9451f9fc3` |
| `targets/eyes/l-eye-corner2-up.target` | `e31bbedfb1d451459a6ebf510a055e4af94eb8f146079fe9a5e7722b0e4aa661` |
| `targets/eyes/l-eye-eyefold-angle-down.target` | `991e20320924d8d5f9f810734a373b04545cef2859d190e759861a9dccfb6c8f` |
| `targets/eyes/l-eye-height1-incr.target` | `75ce5285db2e3721ae5434c8a9d27669eb632da7e588000a112d34264216de20` |
| `targets/eyes/l-eye-height2-incr.target` | `8521b63c1bf07af06194e96e14eb522dce43615ef1139b8117f104f5132fbc69` |
| `targets/eyes/l-eye-push1-in.target` | `8dc07616d8435a382b58fc2d29a5e9a1d6cd4e575cf937d49c57614e8c70f772` |
| `targets/eyes/l-eye-scale-decr.target` | `a66719f1a42badd955fb0c725ac453969d7fda05cc6e4f4770d388b076703dc7` |
| `targets/eyes/l-eye-scale-incr.target` | `f35550dc3170ca1c0aacae0b598ca139e4f1f913f2ccea146ec6ea5b4e050dbb` |
| `targets/eyes/l-eye-trans-in.target` | `a92495e3f6cda144b3c37cc07734ee2735934d263e8c20e4b5763b21650ce26b` |
| `targets/eyes/l-eye-trans-up.target` | `2b84f1cdb80c962505809d8be92524221aeb34fdf0a5b51926fdf2f4e37846d3` |
| `targets/eyes/r-eye-bag-decr.target` | `0834b70b669c5287822b4e8bcc626b7d997b944751f95665a6a510a020c415a1` |
| `targets/eyes/r-eye-bag-incr.target` | `60bdf910850f5cc89bccb2950b5f1a63fa5960e79ec42746cf5f486719e3662f` |
| `targets/eyes/r-eye-corner2-down.target` | `cf227aed9a80fd4250f699aa37e5e0e4b726f2726d6a8f51ed90f706c8b27e30` |
| `targets/eyes/r-eye-corner2-up.target` | `121342afb92d0916ca1fba59df1c45a61dcf08713fd81f6ff67871cfc6a4f14c` |
| `targets/eyes/r-eye-eyefold-angle-down.target` | `9c8fd1c562b22bb11c93e3e9edbd23ce9bb849d2f05fa749c24147e6c541dec1` |
| `targets/eyes/r-eye-height1-incr.target` | `daab8f4115ade91e776f9bb4622926ddd20cff2ddcfe74e1ff3654132b727933` |
| `targets/eyes/r-eye-height2-incr.target` | `35e1f070ab8a77dc103aab81c478f04136f6afec378a7003d8834e49ff02d916` |
| `targets/eyes/r-eye-push1-in.target` | `19b6d4e8af8fbe6821b234c66f8bbf3e1ca043ec79a94750ed30735a250d4ddf` |
| `targets/eyes/r-eye-scale-decr.target` | `f43ba41146723a192c755330aa8baa77b638bc28f3736c448e5ce72e8a588f32` |
| `targets/eyes/r-eye-scale-incr.target` | `e1f4cb48575b60a46589635b99a8b87587ba82d7524a8ac1445ace0ba002e918` |
| `targets/eyes/r-eye-trans-in.target` | `4c494f3503b219b07782ebf78132da81f2b5711232825cf261dcd1ca57add3d6` |
| `targets/eyes/r-eye-trans-up.target` | `f2b2d139f1ab65aabef8483d53636c825ca320b178b51a09644d6942a0b2cafd` |
| `targets/forehead/forehead-scale-vert-decr.target` | `d7b825f28c93766a0ee8e60002b8a0e9c2d8cd2c9b64e7bbd3a278e7103eae1c` |
| `targets/forehead/forehead-scale-vert-incr.target` | `cfe989de3a629665b7147891a9939da30844437f189e39a7d69476cdf7153fbe` |
| `targets/forehead/forehead-temple-decr.target` | `87e64d4445da6c36d19eb1543be6c1047184d2a830314e48d522a1789b921612` |
| `targets/forehead/forehead-trans-forward.target` | `b58ddd3e8a22c9b933b9b6a560599719b4f567ac49eb90560e4a65740eb938c0` |
| `targets/head/head-age-incr.target` | `ff677345bd81e3f439bdf75496bbee620ca3c3f029955a546837afd283abf73a` |
| `targets/head/head-diamond.target` | `7072c718c8476ca38d6758fb7531fd945612d51acdca6555da8a8f770284c41d` |
| `targets/head/head-fat-decr.target` | `00473b6069f9cf6c05a2f1fd0c0bae20bb4ec45e9552bb5695f1d1533f3cc119` |
| `targets/head/head-fat-incr.target` | `075d18cdfea9e781ae0152132bfea97ea9b901ffdece8d5e6866cb1744f10056` |
| `targets/head/head-invertedtriangular.target` | `d236302afe23f2f2d6d753e4b73f91c1220d17dca24417931fe477a232f18116` |
| `targets/head/head-oval.target` | `a17cd3a600588a344babe520fbd4d4edcb096db3328051fe692dfb997a1a678d` |
| `targets/head/head-rectangular.target` | `bbfcbd4d6334df18515e73abb707b8a948adb74e0aba88a728c8e146dd5f4e4b` |
| `targets/head/head-round.target` | `bd96b745b19432ac838f15438aa87e9002f597e59353861721e12e6da0f2c625` |
| `targets/head/head-scale-horiz-decr.target` | `cadb55b340cb94e96131860beb68b2e46204fccc7ee8f963f66cc9d22b03af0c` |
| `targets/head/head-scale-horiz-incr.target` | `31830f645c194c9451cb5f59cffb8e1d2a1c8fb215afb0c2ab36028b2c24570d` |
| `targets/head/head-scale-vert-incr.target` | `d9560ee80b9125da34cc95ece61192a295ab53c50a314c0084ddb3b0f38cc7d6` |
| `targets/head/head-square.target` | `001d0d135d964daf4ad99ba46a0f77c5bc2378f04e53c2b5a20242ab19cbf265` |
| `targets/macrodetails/african-female-baby.target` | `b1d4b5c76c73107b8f433bba6e224addf9da542287612868a02109d0f5a1c235` |
| `targets/macrodetails/african-female-child.target` | `f88b8f252df8a9a3f35f78e1664983e9a30756bca1e454afce39438296eb7b41` |
| `targets/macrodetails/african-female-old.target` | `c165e7caf01aaf45511ebc78a441c8c73ead13231af1a8c6666941345f088b61` |
| `targets/macrodetails/african-female-young.target` | `92d61eeb3c164b421fd5a7c3537ee45e7e1a51de4d49bf312e19c3df2be1d8fc` |
| `targets/macrodetails/african-male-baby.target` | `32ce877fa330805971ca636a78aa736bc486b37118e91d2e4bfb9f1ad2cd48a1` |
| `targets/macrodetails/african-male-child.target` | `5b89c85ed7ba9984b5e57a5844b10eb74ab7fcfa79f77a5a3ec697dd860969ed` |
| `targets/macrodetails/african-male-old.target` | `59ec94956b3525dbb30238d1239b2bce52adc3bfae091f12cd85d2570aa1933c` |
| `targets/macrodetails/african-male-young.target` | `894abc1fbb3d28543a51fef16f89d5d4bdf9aa2e1534413339811a3d47818b7d` |
| `targets/macrodetails/asian-female-baby.target` | `43c2a05ac425c4084f9dc30687a294cc5b61699d7c075985536f7e9c3b23f78d` |
| `targets/macrodetails/asian-female-child.target` | `a4fffea45a475a24a0a7332dac28a07dfd60a9af9eb50b61ed5abd1178197f75` |
| `targets/macrodetails/asian-female-old.target` | `1a90cb281df640df55fbce3acd6588f27b28affeb96a7f693f6f038aefc204d8` |
| `targets/macrodetails/asian-female-young.target` | `095fe79694fa19e1fe98d93009ec116199bd524e081c640351a10eccf2cca1eb` |
| `targets/macrodetails/asian-male-baby.target` | `296f9dd9c9716a0e43afb9dadfb35e11be0ecc1f15d2efae6e903b0e91bc07a5` |
| `targets/macrodetails/asian-male-child.target` | `c1b56e9cc549cd7c463f407557d7adceaa217b528c600d34c19df98bc3d6472e` |
| `targets/macrodetails/asian-male-old.target` | `36dc5a3a135ded33885e814806b0e3668ca5bf44bddcebdee48ae75ae68bc3d3` |
| `targets/macrodetails/asian-male-young.target` | `ed2e8c191cb6b87b4a2d97c80486acb2604fa549316c7aa2a738a5d5a14334dc` |
| `targets/macrodetails/caucasian-female-baby.target` | `2ae0b8f760a3608b8e628b9af80054592d0fd0ac4b7867f81d8fc86b5a75c170` |
| `targets/macrodetails/caucasian-female-child.target` | `17fc408839c0a407bf4efd96d9af7eebcdf20d74698659f3597b0647ed6b147e` |
| `targets/macrodetails/caucasian-female-old.target` | `6560982486c4b1a7a0b1d82b0ad3f09770c16b4f87c8f949537dc9cfc941a0b0` |
| `targets/macrodetails/caucasian-female-young.target` | `118379f6e8ba9266247fdb8788a20e1df40a239f97ced0b9905bcbcc74f6e820` |
| `targets/macrodetails/caucasian-male-baby.target` | `f970a2e354b70f8438508a884cd40a9b2ea5cbd24fa6b89a99071a30720c7417` |
| `targets/macrodetails/caucasian-male-child.target` | `401b9b0349c88dc7aacb81e71f67daf747fecde0f7fd7f3f6e10fb2ce5586d1e` |
| `targets/macrodetails/caucasian-male-old.target` | `b0d2b1d58cba0358af59833740e70229265f7da1c20a11240f4123b7192cfd6d` |
| `targets/macrodetails/caucasian-male-young.target` | `70e228ba7164737dae664454394536fc5935fa48d333c1a97d77e2dc6eacc5f5` |
| `targets/macrodetails/height/female-child-averagemuscle-averageweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/female-child-averagemuscle-maxweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/female-child-minmuscle-averageweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/female-child-minmuscle-maxweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/female-old-averagemuscle-averageweight-minheight.target` | `9f2c08a5fd89815d9ae523b4965261064d79e78aad50eb9a8fa731c79ec40540` |
| `targets/macrodetails/height/female-old-averagemuscle-maxweight-minheight.target` | `9f2c08a5fd89815d9ae523b4965261064d79e78aad50eb9a8fa731c79ec40540` |
| `targets/macrodetails/height/female-old-minmuscle-averageweight-minheight.target` | `9f2c08a5fd89815d9ae523b4965261064d79e78aad50eb9a8fa731c79ec40540` |
| `targets/macrodetails/height/female-old-minmuscle-maxweight-minheight.target` | `a31a8e984434f3c2191c68e1888ddf6ac723706de974587cc69ec999895286c5` |
| `targets/macrodetails/height/female-young-averagemuscle-averageweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/female-young-averagemuscle-maxweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/female-young-minmuscle-averageweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/female-young-minmuscle-maxweight-minheight.target` | `375857dff927f67da53786fc5ac0545c473f4959e3b326727b6b91f49ebdd2e3` |
| `targets/macrodetails/height/male-child-averagemuscle-averageweight-maxheight.target` | `0d093cad7d4d968756164a21d719aae4deb9e315ac97291d41f32b035ccf6100` |
| `targets/macrodetails/height/male-child-averagemuscle-minweight-maxheight.target` | `0d093cad7d4d968756164a21d719aae4deb9e315ac97291d41f32b035ccf6100` |
| `targets/macrodetails/height/male-child-minmuscle-averageweight-maxheight.target` | `0d093cad7d4d968756164a21d719aae4deb9e315ac97291d41f32b035ccf6100` |
| `targets/macrodetails/height/male-child-minmuscle-minweight-maxheight.target` | `0d093cad7d4d968756164a21d719aae4deb9e315ac97291d41f32b035ccf6100` |
| `targets/macrodetails/height/male-old-averagemuscle-averageweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-old-averagemuscle-averageweight-minheight.target` | `76a79d873dc0820ae336645903591f8e6a8adc69865210a6a66f49908caa810b` |
| `targets/macrodetails/height/male-old-averagemuscle-maxweight-minheight.target` | `76a79d873dc0820ae336645903591f8e6a8adc69865210a6a66f49908caa810b` |
| `targets/macrodetails/height/male-old-averagemuscle-minweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-old-maxmuscle-averageweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-old-maxmuscle-minweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-old-minmuscle-averageweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-old-minmuscle-averageweight-minheight.target` | `76a79d873dc0820ae336645903591f8e6a8adc69865210a6a66f49908caa810b` |
| `targets/macrodetails/height/male-old-minmuscle-maxweight-minheight.target` | `2f2aa67a2bef2474867f5c101a6822d0cab264decbb5ec05f8577552d595bf78` |
| `targets/macrodetails/height/male-old-minmuscle-minweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-young-averagemuscle-averageweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-young-averagemuscle-averageweight-minheight.target` | `76a79d873dc0820ae336645903591f8e6a8adc69865210a6a66f49908caa810b` |
| `targets/macrodetails/height/male-young-averagemuscle-maxweight-minheight.target` | `76a79d873dc0820ae336645903591f8e6a8adc69865210a6a66f49908caa810b` |
| `targets/macrodetails/height/male-young-averagemuscle-minweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-young-maxmuscle-averageweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-young-maxmuscle-minweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-young-minmuscle-averageweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/height/male-young-minmuscle-averageweight-minheight.target` | `76a79d873dc0820ae336645903591f8e6a8adc69865210a6a66f49908caa810b` |
| `targets/macrodetails/height/male-young-minmuscle-maxweight-minheight.target` | `6a09165857ab21cb890c09f67f8d209cdc19564b277155e17e48e18de07be885` |
| `targets/macrodetails/height/male-young-minmuscle-minweight-maxheight.target` | `3baacc70187410ebba2b62c56a53775266ab859b7844d47e658d36ee78493621` |
| `targets/macrodetails/universal-female-baby-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-female-baby-averagemuscle-minweight.target` | `9bfb8e4f6813c36e6dbffa426f97245dcaf68802e95cbb540b3b75b5a20c5174` |
| `targets/macrodetails/universal-female-baby-minmuscle-averageweight.target` | `eabee9dc7a10d497d773c695d644bdef1c12eff83f4ef75ad22a43deb8164aef` |
| `targets/macrodetails/universal-female-baby-minmuscle-minweight.target` | `a22bb4435518fbf4d519149eb1979c8445d9cdaf70582cf2ea4a36f65d279d14` |
| `targets/macrodetails/universal-female-child-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-female-child-averagemuscle-maxweight.target` | `311017f8768f42de2f4fa9142381de527a3a3e8bef09190f97e5cd17f5ec4c2a` |
| `targets/macrodetails/universal-female-child-averagemuscle-minweight.target` | `a48d2f7589706e61f5776f115bfe30ce2e12dd1d4cdd5680f288b0e5d6ee69b6` |
| `targets/macrodetails/universal-female-child-minmuscle-averageweight.target` | `5d2f9ef31873c6f8bd7b639206b4d78ce24919dda341b97ff62adce5ea65a197` |
| `targets/macrodetails/universal-female-child-minmuscle-maxweight.target` | `adbe50e6a09db6087ad7e936f0990ef3d22c2a8ea8c30f2409299f27d4fcb592` |
| `targets/macrodetails/universal-female-child-minmuscle-minweight.target` | `7e4b2d9b4569e477b235e3123eb8e7f5f1a0a5fbf15f050dbba78d991b43a627` |
| `targets/macrodetails/universal-female-old-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-female-old-averagemuscle-maxweight.target` | `c7ff884ece15a4ea161bf9843c9668261e486135aa4c408ecc88dd7e5bc366b2` |
| `targets/macrodetails/universal-female-old-averagemuscle-minweight.target` | `ebb291456482aab827ca0d0bb3928553b422ee0fc6900ae9c9d5fa75195dc23a` |
| `targets/macrodetails/universal-female-old-minmuscle-averageweight.target` | `89c2756e3abacf3d2fb9fae1cc05e68c3e0a244ba2ff244a1f3831da5897a26b` |
| `targets/macrodetails/universal-female-old-minmuscle-maxweight.target` | `788850da7e8e75f74f37003a91473270d84a6e599b5851ed7a6fecafff8fdbd8` |
| `targets/macrodetails/universal-female-old-minmuscle-minweight.target` | `806f995cb9356c70645da92a6b64dddbd8de9ac5480420f64b6d1a651cff254d` |
| `targets/macrodetails/universal-female-young-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-female-young-averagemuscle-maxweight.target` | `3648e7f9b34d947726161b563b90ba92b29860bac4c4f82aea3cec37bad2bb4e` |
| `targets/macrodetails/universal-female-young-averagemuscle-minweight.target` | `e53a4afc87ac2703460a59e8290b1111478aeee5c02ece6735328c1f8c62eb63` |
| `targets/macrodetails/universal-female-young-minmuscle-averageweight.target` | `ab588aadac1ce474969f38b3dbc08c2dc081e861a223f70250e5cae135d054a3` |
| `targets/macrodetails/universal-female-young-minmuscle-maxweight.target` | `66600ccaea3d4c54b1427c81f49160a7cbb2794fbcb7a695ec6e6a4743d72364` |
| `targets/macrodetails/universal-female-young-minmuscle-minweight.target` | `856167f0a03efedd69f91e1cbad065957c8e8fef6acaaaf5b85a32b0f018fa67` |
| `targets/macrodetails/universal-male-baby-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-male-baby-averagemuscle-minweight.target` | `19f83504f9272c18c0c14694b29b2cebdf348033495299bf99f68881e8dd4b6f` |
| `targets/macrodetails/universal-male-baby-minmuscle-averageweight.target` | `9ad53b6a261466d772b6ff8b713b3fb8738b4c7a3c92ba21c9d9a0007adcebb5` |
| `targets/macrodetails/universal-male-baby-minmuscle-minweight.target` | `4a404ef92cf37904db80615928e6bf50b0fa7fd0c651e8b9d78b8a99cac55d8d` |
| `targets/macrodetails/universal-male-child-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-male-child-averagemuscle-minweight.target` | `03a9c12855ea7bea9b07191f1d02b6f1e887f118864854e61b8c14bcc110db3c` |
| `targets/macrodetails/universal-male-child-minmuscle-averageweight.target` | `9ae65451e36ad2f282b6298acae1af45ec395cf6acdeca70814e0e607bdfd5d5` |
| `targets/macrodetails/universal-male-child-minmuscle-minweight.target` | `2526baed3cd8001f4eb8593dfcc8aa7790ada8c2e23ac3a13188f0e8b93abbe7` |
| `targets/macrodetails/universal-male-old-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-male-old-averagemuscle-maxweight.target` | `ac49086cf6a33f38fa3e0208c3036d335a70529e22f15f0836244b7c7448c10b` |
| `targets/macrodetails/universal-male-old-averagemuscle-minweight.target` | `dd7cae80610fc806b424f0b26d43994060053c9dd15f141001ca4e60479ddd5e` |
| `targets/macrodetails/universal-male-old-maxmuscle-averageweight.target` | `6385a3125af0dbc445b8f2a10100166ba93a7c62ac2d49a13557feb3791f2c74` |
| `targets/macrodetails/universal-male-old-maxmuscle-minweight.target` | `bfe62f32e70f1e178af19437c0e86af21a68afaaaffd0f255b5679d72545420b` |
| `targets/macrodetails/universal-male-old-minmuscle-averageweight.target` | `761fbb7b920b2ebf0d00c94b5743709bc90a5a2a0410fe3d57dea34c99715751` |
| `targets/macrodetails/universal-male-old-minmuscle-maxweight.target` | `57ba4273844dfbf03b5548059b577901502354845f30389d9f4b083689b636a2` |
| `targets/macrodetails/universal-male-old-minmuscle-minweight.target` | `2d2f1bc78b1ac1f87adcf4e632a58bfb1237ab1f4b8b5527f2e6907d38b2364d` |
| `targets/macrodetails/universal-male-young-averagemuscle-averageweight.target` | `4ba5396ddabda448ece15650a566fbebfbb10239256ccb201e8f883429e12249` |
| `targets/macrodetails/universal-male-young-averagemuscle-maxweight.target` | `3e77ff5a07a9b870db5226507e1cf8a295f0e09c109fb72142770f5f50427b5e` |
| `targets/macrodetails/universal-male-young-averagemuscle-minweight.target` | `fac0d53b7051f4d1f06230d0b419e916eb5bae5ce67c031a9998fdde05229755` |
| `targets/macrodetails/universal-male-young-maxmuscle-averageweight.target` | `c171ff9cc95e96273beb3e3b1969a01988c2d4982ebc6fe04bf81cf72ee3b295` |
| `targets/macrodetails/universal-male-young-maxmuscle-minweight.target` | `5873f11edc96fde72a79ec35fa1d292a6a1a594b5eadfd82d59faf48834561de` |
| `targets/macrodetails/universal-male-young-minmuscle-averageweight.target` | `aa2bd57c3d82cbcbaee3f35e75c7d03952bbb9624003d7ee6f1aa50e04bfa5ba` |
| `targets/macrodetails/universal-male-young-minmuscle-maxweight.target` | `14580444f1480b1c6b396973f8c040cc36e5ca8914addf17d11c5a023a958de2` |
| `targets/macrodetails/universal-male-young-minmuscle-minweight.target` | `3af713db636eb41f32af5010981bad30efe743a3ab1d4a61c619c664b610a51a` |
| `targets/mouth/mouth-angles-up.target` | `8ddc2f53f4264742f4e10ddafd128e059e09c6a4268a2722e9495bad0f274898` |
| `targets/mouth/mouth-lowerlip-volume-decr.target` | `45f1fe355546cdaa86581512810ee1cd2c6971ac67ffb46d3391ac438e539d15` |
| `targets/mouth/mouth-lowerlip-volume-incr.target` | `dbdaf045b00c67bf8672d53bc8cf94eb3e3dea316de6fe18a278f7080564c65d` |
| `targets/mouth/mouth-scale-horiz-decr.target` | `07a9ef160755467a470bd0a1df035143d83ebddbc12e4612e69e93a64644405c` |
| `targets/mouth/mouth-scale-horiz-incr.target` | `ccfc39cca249883ebc46af6f2c96c4130df13a67ebce30a2550af17a48637770` |
| `targets/mouth/mouth-upperlip-volume-decr.target` | `20b285d94ecb62cf605907d65659ab11ff760dbb938ba9ae7fc13429b1e3ba16` |
| `targets/mouth/mouth-upperlip-volume-incr.target` | `b124cbd9b9be318264f61a143da603b42e0357ed92b4b6afd1b31a83daaf8568` |
| `targets/neck/neck-double-incr.target` | `095d6a532e3cb4da3cef1f41b940b5fec830a90e61b0ddf8b56d84f9021a2217` |
| `targets/neck/neck-scale-horiz-decr.target` | `9f63b4b73461064d2f5173eefe7f3929870025b040c2fe70a5508be493067c99` |
| `targets/nose/nose-hump-decr.target` | `036f94479be3cd896d01eb30916af67eaf37b9e1442b97bbffb524fcbe83a04b` |
| `targets/nose/nose-hump-incr.target` | `87f167e76cc908e8f28fed8623cf55e737f59499e8338cfe78f5d635382a5191` |
| `targets/nose/nose-point-down.target` | `decda7e7827d53f0906663d10ff6ee0173d501b8f3bf30dda3540e4465fa6021` |
| `targets/nose/nose-point-up.target` | `c8d556af4cc6fe5fbf340b1950156fffad3835524a191b47074466f244a92047` |
| `targets/nose/nose-point-width-decr.target` | `b9abb0a0fa7acf3208acee76ab9e329c89b4e7b6c83fcf8429ffd004aae1a4cc` |
| `targets/nose/nose-point-width-incr.target` | `c6dca10cdc77721b2e90dad9eef5e56f6c69359687de2e9aa2a965cfe598c56f` |
| `targets/nose/nose-scale-depth-decr.target` | `b46c35046c9c451b7ffe77acc0573bd945d7c6acaefe43d8c21912d4ce1a6e4c` |
| `targets/nose/nose-scale-depth-incr.target` | `6bb03c3065e048d6e9abbcfa58961bfbe1753a307be0d3de477cac6aeaf5f750` |
| `targets/nose/nose-scale-vert-decr.target` | `a154747135740f63f60df812024fcde24df2a6713effa3c6f27797aeee7d3311` |
| `targets/nose/nose-scale-vert-incr.target` | `b87163e4272d77bcdb7b51328504167f71a7a47b630dc9b13da9c68e0f06c20f` |
| `targets/nose/nose-volume-incr.target` | `510730156376c91322f7391154a211c7222184c24c48f3345b7212dfbc583738` |
| `targets/nose/nose-width1-decr.target` | `91a63986af9115fe944f2a3f1177e1eed2ebe8cdd9037a4734d95bd36231d9f4` |
| `targets/nose/nose-width1-incr.target` | `d340bc76601f9061826849d2fc9146ba6fbf7ee0604799849a417c934f53bea0` |
| `targets/nose/nose-width2-incr.target` | `13a9ab9ab6429a5875b47fe90cb33a4d754258af63819ee8913a93d61f312d76` |
| `targets/nose/nose-width3-decr.target` | `eb3e782e1b335f10c68be43ccc75bea98193f330b4d0c7f98f9773f580ce12c3` |
| `targets/nose/nose-width3-incr.target` | `32a88f1b999ea83f57889dda7fbda05347b57b41e0118e7c4cd4466e6b0ba6ec` |
