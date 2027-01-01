# Dice icons V3: upload ledger (2026-12-15)

All 63 owner icons in `Assets/UI/icons/dice/_v2/` (1024x1024 RGBA) were uploaded as group-owned Images (Open Cloud, groupId 33284082, `POST /assets/v1/assets`, assetType Image, display name `DieIcon_<id>_<Name>`), polled via `GET /assets/v1/operations/<id>`: every asset Approved. Wired into `Sprites.Dice[<Display name without spaces>]` and `Sprites.DieArt[<die id>]` in `src/client/Controllers/Sprites.luau` (the earlier icon sets are in git history). The PNGs stay where the owner put them (`Assets/` is gitignored); nothing was renamed.

To redo one: upload the PNG the same way, then replace that die's `rbxassetid://` line in `Sprites.Dice`.

Ambiguous (best fit, owner to confirm): `E09_Snapfist` = E09 Snapfist (boxing glove on a shockwave: shrimp punch), `L08_Arbiter` = L08 Arbiter (eight-handled wheel), `E10_Shadowpack` = E10 Shadowpack, `R15_Clapswap` = R15 Clapswap, `E05_Penance` = E05 Penance, `M04_TwinVoid` = M04 Twin Void, `S04_Sanguine` = M01 Sanguine, `S03_Revenant` = S03 Revenant.

| Die | Name | File | Asset id |
|---|---|---|---|
| C01 | Manacite | C01_Manacite.png | 129992145769758 |
| C02 | Flurry | C02_Flurry.png | 86468744947852 |
| C03 | Mauler | C03_Mauler.png | 77518821280036 |
| C04 | Venomfang | C04_Venomfang.png | 133927763267028 |
| C05 | Deadeye | C05_Deadeye.png | 136730549748175 |
| C06 | Ripple | C06_Ripple.png | 132401519472075 |
| C07 | Voltnap | C07_Voltnap.png | 112525729343119 |
| C08 | Feral | C08_Feral.png | 107526614682837 |
| C09 | Corvid | C09_Corvid.png | 100423578535114 |
| C10 | Ribbonlash | C10_Ribbonlash.png | 115397976476046 |
| C11 | Hustle | C11_Hustle.png | 103184787116932 |
| C12 | Telekin | C12_Telekin.png | 126354056693473 |
| C13 | Paper Tag | C13_PaperTag.png | 137631430456840 |
| C14 | Lucky Cat | C14_LuckyCat.png | 82450327532372 |
| C15 | Shapeling | C15_Shapeling.png | 138888286789345 |
| C16 | Echo Fist | C16_EchoFist.png | 105861790718028 |
| C17 | Hushword | C17_Hushword.png | 108703004054266 |
| C18 | Glaive | C18_Glaive.png | 127270434946641 |
| C19 | Mender | C19_Mender.png | 140320120256578 |
| C20 | Poppet | C20_Poppet.png | 124719752206517 |
| E01 | Umbra | E01_Umbra.png | 80936986130069 |
| E02 | Effigy | E02_Effigy.png | 91371569241195 |
| E03 | Rimelord | E03_Rimelord.png | 85843619945244 |
| E04 | Ardent | E04_Ardent.png | 96147642004979 |
| E05 | Penance | E05_Penance.png | 93413003014281 |
| E06 | Scargale | E06_Scargale.png | 100229263143206 |
| E07 | Grasp | E07_Grasp.png | 127344922736524 |
| E08 | Dissonance | E08_Dissonance.png | 109636848358578 |
| E09 | Snapfist | E09_Snapfist.png | 107596327994073 |
| E10 | Shadowpack | E10_Shadowpack.png | 104143461493612 |
| E11 | Soulmold | E11_Soulmold.png | 114645428492214 |
| E12 | Black Spark | E12_BlackSpark.png | 99543043242292 |
| L01 | Carapax | L01_Carapax.png | 92529625059670 |
| L02 | Warchant | L02_Warchant.png | 91473904800082 |
| L03 | Lunaris | L03_Lunaris.png | 131204848089706 |
| L04 | Dream Rail | L04_DreamRail.png | 137455727269105 |
| L05 | Gigabot | L05_Gigabot.png | 117826083545529 |
| L06 | Phantom | L06_Phantom.png | 132238891895175 |
| L07 | Sealcube | L07_Sealcube.png | 85889950581209 |
| L08 | Arbiter | L08_Arbiter.png | 98757933984345 |
| M01 | Sanguine | S04_Sanguine.png | 88865593651730 |
| M02 | Solstice | M02_Solstice.png | 131303383965650 |
| M03 | Hellrush | M03_Hellrush.png | 128874027027381 |
| M04 | Twin Void | M04_TwinVoid.png | 107913339316643 |
| R01 | Verdict | R01_Verdict.png | 73287967181236 |
| R02 | Bounty | R02_Bounty.png | 137000332341002 |
| R03 | Swarmer | R03_Swarmer.png | 110265349130487 |
| R04 | Gate Hound | R04_GateHound.png | 88482577893684 |
| R05 | Haze | R05_Haze.png | 77318674324685 |
| R06 | Papilio | R06_Papilio.png | 98180117639780 |
| R07 | Taiko | R07_Taiko.png | 111244987662143 |
| R08 | Bamboo | R08_Bamboo.png | 102459195025647 |
| R09 | Silkflip | R09_Silkflip.png | 78349823234728 |
| R10 | Maleye | R10_Maleye.png | 90697999177479 |
| R11 | Bassline | R11_Bassline.png | 117584439856072 |
| R12 | Brolly | R12_Brolly.png | 115709693609743 |
| R13 | Hemobow | R13_Hemobow.png | 84024510258860 |
| R14 | Duskveil | R14_Duskveil.png | 103786204712361 |
| R15 | Clapswap | R15_Clapswap.png | 92137748456780 |
| R16 | Vowcoin | R16_Vowcoin.png | 98567806055369 |
| S01 | Abductor | S01_Abductor.png | 125653770929093 |
| S02 | Ruinshrine | S02_Ruinshrine.png | 117171240969589 |
| S03 | Revenant | S03_Revenant.png | 106321346420582 |
| M01 | Dreadwing | M01_Dreadwing.png | 116111899913062 |
