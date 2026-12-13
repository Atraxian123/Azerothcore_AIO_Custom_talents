-- Which specializations may choose an affinity (acore_characters, MySQL 8.0).
-- Run after affinity_migration.sql. An affinity with NO rows here is open to every spec.
CREATE TABLE IF NOT EXISTS `aa_affinity_spec` (
  `IDAffinity`     int unsigned NOT NULL,
  `Specialization` int unsigned NOT NULL COMMENT 'aaa_custom_spell_tab.Id',
  PRIMARY KEY (`IDAffinity`,`Specialization`),
  CONSTRAINT `fk_affspec_affinity` FOREIGN KEY (`IDAffinity`) REFERENCES `aa_affinity` (`ID`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- Example: only Fire (2) and Frost (3) mages may choose Arcane Affinity.
-- INSERT INTO `aa_affinity_spec` (`IDAffinity`,`Specialization`)
-- SELECT `ID`, 2 FROM `aa_affinity` WHERE `AffinitySpell` = 92001
-- UNION SELECT `ID`, 3 FROM `aa_affinity` WHERE `AffinitySpell` = 92001;
