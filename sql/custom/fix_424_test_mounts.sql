-- #424: three newer mounts as a test: Ivory Cloud Serpent, Mighty Caravan Brutosaur, Alunira. Needs a worldserver restart.
-- The models are only in the MountTest client copy: do not teach these mounts to players before a client update ships them.
-- Undo: undo_424_test_mounts.sql
START TRANSACTION;

-- CreatureModelData (0x7F695FA5)
INSERT INTO hotfixes.creature_model_data (ID, ModelScale, FootprintTextureLength, FootprintTextureWidth, FootprintParticleScale, CollisionWidth, CollisionHeight, MountHeight, GeoBox1, GeoBox2, GeoBox3, GeoBox4, GeoBox5, GeoBox6, WorldEffectScale, AttachedEffectScale, MissileCollisionRadius, MissileCollisionPush, MissileCollisionRaise, OverrideLootEffectScale, OverrideNameScale, OverrideSelectionRadius, TamedPetBaseScale, HoverHeight, Flags, FileDataID, SizeClass, BloodID, FootprintTextureID, FoleyMaterialID, FootstepCameraEffectID, DeathThudCameraEffectID, SoundID, CreatureGeosetDataID) VALUES
(10767, 1.0, 60.0, 45.0, 1.0, 0.611111, 2.03128, 7.10735, -10.7093, -3.8874, -0.179819, 7.3217, 3.7457, 11.9022, 2.0, 4.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 12296, 1881816, 1, 1, 5, 0, 0, 0, 0, 0),
(14692, 1.0, 18.0, 12.0, 1.0, 0.611111, 2.03128, 1.80055, -5.61713, -2.47091, -1.40323, 2.37985, 2.01996, 2.96926, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0, 1900210, 0, 18, 5, 0, 0, 0, 0, 0);

-- CreatureDisplayInfo (0xBFDAF9F1)
INSERT INTO hotfixes.creature_display_info (ID, CreatureModelScale, ModelID, NPCSoundID, SizeClass, Flags, Gender, ExtendedDisplayInfoID, PortraitTextureFileDataID, CreatureModelAlpha, SoundID, PlayerOverrideScale, PortraitCreatureDisplayInfoID, BloodID, ParticleColorID, DissolveEffectID, ObjectEffectPackageID, AnimReplacementSetID, UnarmedWeaponType, StateSpellVisualKitID, PetInstanceScale, MountPoofSpellVisualKitID, TextureVariationFileDataID1, TextureVariationFileDataID2, TextureVariationFileDataID3) VALUES
(94672, 1.0, 4352, 0, 1, 0, 2, 0, 0, 255, 0, 0.0, 0, 0, 0, 0, 637, 0, -1, 0, 1.0, 0, 2905480, 2905481, 587719),
(83632, 0.75, 10767, 0, 1, 0, 2, 0, 0, 255, 0, 0.0, 0, 0, 0, 0, 0, 0, -1, 0, 1.0, 0, 1881958, 1881966, 0),
(119480, 1.0, 14692, 0, 0, 0, 2, 0, 0, 255, 0, 0.0, 0, 0, 0, 0, 0, 0, -1, 0, 0.7, 0, 5551874, 5551879, 0);

-- Mount (0x96737A41)
INSERT INTO hotfixes.mount (Name, Description, SourceText, SourceSpellID, MountFlyRideHeight, MountTypeID, Flags, SourceTypeEnum, ID, PlayerConditionID, UiModelSceneID) VALUES
('Mighty Caravan Brutosaur', 'Brutosaurs are used by the Zandalari Empire as both weapons of war and enormous, mobile trading posts.', '|cFFFFD200Vendor: |rTalutu|n|cFFFFD200Zone: |rZuldazar|n|cFFFFD200Cost: |r5000000|TINTERFACE\\MONEYFRAME\\UI-GOLDICON.BLP:0|t|n|n|cFFFFD200Vendor: |rTricky Nick|n|cFFFFD200Zone: |rTiragarde Sound|n|cFFFFD200Cost: |r5000000|TINTERFACE\\MONEYFRAME\\UI-GOLDICON.BLP:0|t', 264058, 0.0, 230, 64, 2, 1039, 0, 4),
('Ivory Cloud Serpent', 'Ivory Cloud Serpents are often mistaken for roaring thunder as they tear through the skies with blistering speed.', '|cFFFFD200Drop:|r Ivory Cloud Serpent|n|cFFFFD200Zone:|r Vale of Eternal Blossoms', 315014, 2.0, 248, 192, 0, 1311, 0, 4),
('Alunira', 'For so long, the very embodiment of the clouds laid trapped atop a mountain of lightning. And at last, I can feel the wind at my back once again.', '|cFFFFD200Vendor: |rChallenger Glazerus|n|cFFFFD200Zone: |rDalaran|n|cFFFFD200Cost: |r4000|Tinterface/icons/inv_misc_ribbon_01.BLP:0|t', 447213, 0.0, 248, 0, 0, 2176, 0, 4);

-- MountXDisplay (0x7900AC49)
INSERT INTO hotfixes.mount_x_display (ID, CreatureDisplayInfoID, PlayerConditionID, MountID) VALUES
(961, 83632, 0, 1039),
(1287, 94672, 0, 1311),
(2494, 119480, 0, 2176);

-- Spell (0xE111669E)
INSERT INTO hotfixes.spell (ID, Name, NameSubtext, Description, AuraDescription) VALUES
(264058, 'Mighty Caravan Brutosaur', '', 'Summons and dismisses your Mighty Caravan Brutosaur.', '$?j1g[Increases ground speed by $j1g%. ][]$?j1f[Increases flight speed by $j1f%. ][]$?j1s[Increases swim speed by $j1s%. ][]'),
(315014, 'Ivory Cloud Serpent', '', 'Summons and dismisses this mount.', '$?j1g[Increases ground speed by $j1g%. ][]$?j1f[Increases flight speed by $j1f%. ][]$?j1s[Increases swim speed by $j1s%. ][]'),
(447213, 'Alunira', '', 'Summons and dismisses this mount.', '$?j1g[Increases ground speed by $j1g%. ][]$?j1f[Increases flight speed by $j1f%. ][]$?j1s[Increases swim speed by $j1s%. ][]');

-- SpellMisc (0xC603EE28)
INSERT INTO hotfixes.spell_misc (ID, CastingTimeIndex, DurationIndex, RangeIndex, SchoolMask, SpellIconFileDataID, Speed, ActiveIconFileDataID, LaunchDelay, DifficultyID, Attributes1, Attributes2, Attributes3, Attributes4, Attributes5, Attributes6, Attributes7, Attributes8, Attributes9, Attributes10, Attributes11, Attributes12, Attributes13, Attributes14, SpellID) VALUES
(337226, 16, 21, 1, 1, 1881827, 0.0, 0, 0.0, 0, 269844752, 0, 0, 536870912, 0, 0, 131072, 0, 4096, 0, 0, 0, 0, 0, 264058),
(389620, 16, 21, 1, 1, 3229535, 0.0, 0, 0.0, 0, 269844752, 0, 0, 536870912, 0, 0, 131072, 0, 4096, 0, 0, 0, 0, 0, 315014),
(739628, 16, 21, 1, 1, 5551884, 0.0, 0, 0.0, 0, 269582608, 0, 0, 0, 0, 0, 131072, 0, 4096, 0, 0, 0, 0, 0, 447213);

-- SpellEffect (0xF04238A5)
INSERT INTO hotfixes.spell_effect (ID, Effect, EffectBasePoints, EffectIndex, EffectAura, DifficultyID, EffectAmplitude, EffectAuraPeriod, EffectBonusCoefficient, EffectChainAmplitude, EffectChainTargets, EffectDieSides, EffectItemType, EffectMechanic, EffectPointsPerResource, EffectRealPointsPerLevel, EffectTriggerSpell, EffectPosFacing, EffectAttributes, BonusCoefficientFromAP, PvpMultiplier, Coefficient, Variance, ResourceCoefficient, GroupSizeBasePointsCoefficient, EffectSpellClassMask1, EffectSpellClassMask2, EffectSpellClassMask3, EffectSpellClassMask4, EffectMiscValue1, EffectMiscValue2, EffectRadiusIndex1, EffectRadiusIndex2, ImplicitTarget1, ImplicitTarget2, SpellID) VALUES
(707213, 6, 0, 0, 78, 0, 0.0, 0, 0.0, 1.0, 0, 0, 0, 0, 0.0, 0.0, 0, 0.0, 0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0, 0, 0, 0, 305, 230, 0, 0, 1, 0, 264058),
(798453, 6, 0, 0, 78, 0, 0.0, 0, 0.0, 1.0, 0, 0, 0, 0, 0.0, 0.0, 0, 0.0, 0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0, 0, 0, 0, 64977, 248, 0, 0, 1, 0, 315014),
(1145069, 6, 0, 0, 78, 0, 0.0, 0, 0.0, 1.0, 0, 0, 0, 0, 0.0, 0.0, 0, 0.0, 0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0, 0, 0, 0, 60941, 230, 0, 0, 1, 0, 447213);

-- SpellCategories (0xDBE7F829)
INSERT INTO hotfixes.spell_categories (ID, Category, StartRecoveryCategory, ChargeCategory, DifficultyID, DefenseType, DispelType, Mechanic, PreventionType, SpellID) VALUES
(68359, 0, 0, 0, 0, 0, 0, 21, 0, 264058),
(89288, 0, 0, 0, 0, 0, 0, 21, 0, 315014);

-- SpellInterrupts (0x668FAE03)
INSERT INTO hotfixes.spell_interrupts (ID, DifficultyID, InterruptFlags, AuraInterruptFlags1, AuraInterruptFlags2, ChannelInterruptFlags1, ChannelInterruptFlags2, SpellID) VALUES
(130438, 0, 31, 0, 0, 0, 0, 264058),
(145125, 0, 31, 0, 0, 0, 0, 315014),
(207827, 0, 31, 0, 0, 0, 0, 447213);

-- SpellXSpellVisual (0x27B7A01A)
INSERT INTO hotfixes.spell_x_spell_visual (SpellVisualID, ID, Probability, CasterPlayerConditionID, CasterUnitConditionID, ViewerPlayerConditionID, ViewerUnitConditionID, SpellIconFileID, ActiveIconFileID, Flags, DifficultyID, Priority, SpellID) VALUES
(76689, 251941, 1.0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 264058),
(25148, 281789, 1.0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 315014);

INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordId, Timestamp, Deleted) VALUES
(2345212, 2137612197, 10767, 0, 0),
(2345213, 2137612197, 14692, 0, 0),
(2345214, 3218799089, 94672, 0, 0),
(2345215, 3218799089, 83632, 0, 0),
(2345216, 3218799089, 119480, 0, 0),
(2345217, 2524150337, 1039, 0, 0),
(2345218, 2524150337, 1311, 0, 0),
(2345219, 2524150337, 2176, 0, 0),
(2345220, 2030087241, 961, 0, 0),
(2345221, 2030087241, 1287, 0, 0),
(2345222, 2030087241, 2494, 0, 0),
(2345223, 3776013982, 264058, 0, 0),
(2345224, 3776013982, 315014, 0, 0),
(2345225, 3776013982, 447213, 0, 0),
(2345226, 3322146344, 337226, 0, 0),
(2345227, 3322146344, 389620, 0, 0),
(2345228, 3322146344, 739628, 0, 0),
(2345229, 4030871717, 707213, 0, 0),
(2345230, 4030871717, 798453, 0, 0),
(2345231, 4030871717, 1145069, 0, 0),
(2345232, 3689412649, 68359, 0, 0),
(2345233, 3689412649, 89288, 0, 0),
(2345234, 1720692227, 130438, 0, 0),
(2345235, 1720692227, 145125, 0, 0),
(2345236, 1720692227, 207827, 0, 0),
(2345237, 666345498, 251941, 0, 0),
(2345238, 666345498, 281789, 0, 0);
COMMIT;
