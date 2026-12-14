-- Loadouts and per-specialization action bars (acore_characters). Run before using patch 012.
CREATE TABLE IF NOT EXISTS `aa_character_loadouts` (
  `guid`           int unsigned NOT NULL,
  `Specialization` int unsigned NOT NULL,
  `Slot`           int unsigned NOT NULL,
  `Name`           varchar(64)  NOT NULL,
  `Talents`        text         NOT NULL,
  `ActionBars`     mediumtext   NOT NULL,
  PRIMARY KEY (`guid`,`Specialization`,`Slot`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `aa_character_actionbars` (
  `guid`           int unsigned NOT NULL,
  `Specialization` int unsigned NOT NULL,
  `ActionBars`     mediumtext   NOT NULL,
  PRIMARY KEY (`guid`,`Specialization`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
