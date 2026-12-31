extends RefCounted
## Authored five-chapter journey: distinct rooms, branches and puzzle mechanics.
const AREAS := {
  "trailhead": {
    "name": "Trailhead",
    "zone": 1,
    "spawn": [
      2,
      7
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T....TT.,,,...~~~~.T",
      "T.H..TTb,,,...~~~~.T",
      "T.=....=......~~~~.T",
      "T.=....=..d........T",
      "T.==a=============>T",
      "T.=........TT..c...T",
      "T.@....,,,.TT..=,,.T",
      "T.=....,,,..P..=,,.T",
      "T..................T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Old Ferrin",
        "text": "The Wyrm has darkened our roads. Learn a Strike and Spark in the glade. My house restores health and spirit.",
        "flag": "ferrin",
        "requires": [],
        "xp": 4
      },
      "b": {
        "title": "Mossling lesson",
        "text": "A Mossling is blocking the practice path. Strike is free; Spark costs 4 spirit.",
        "flag": "lesson",
        "requires": [
          "ferrin"
        ],
        "battle": "mossling",
        "reward": "The Mossling hops away. You have learned the rhythm of a turn."
      },
      "c": {
        "title": "Dusk Bat lesson",
        "text": "A Dusk Bat circles the sign. Spark uses 4 spirit. Strike restores 1 spirit during the campaign; guard charged blows.",
        "flag": "trail_clear",
        "requires": [
          "lesson"
        ],
        "battle": "duskbat",
        "reward": "The village road is clear. Your training has made you stronger.",
        "xp": 3
      },
      "d": {
        "title": "Trail sign",
        "text": "Amber grass may hide a foe. Roads are safe. Press A facing a landmark, or step into it. Visit a house or flask to restore spirit.",
        "flag": "",
        "requires": []
      },
      "H": {
        "title": "Ferrin’s house",
        "text": "Rest by the fire.",
        "flag": "",
        "requires": [],
        "rest": true
      },
      "P": {
        "title": "Ember tea",
        "text": "One restorative flask.",
        "flag": "",
        "requires": [],
        "flask": true
      }
    },
    "doors": {
      ">": {
        "title": "To Hearthwick",
        "target": "village",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "trail_clear"
        ]
      }
    }
  },
  "village": {
    "name": "Hearthwick Market",
    "zone": 2,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T.TTT.....^....TTTTT",
      "T.TTT.....=....TTTTT",
      "T.g..a....b...c....T",
      "T....=....=...=....T",
      "T<@===============>T",
      "T....=....=...=....T",
      "T....d....e...H.f..T",
      "T.TTT..........TTTTT",
      "T.TTT..........TTTTT",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Mayor Sera",
        "text": "The grain mill has stopped and Boar blocks the orchard. Bring flour back. Ask the smith for a tool before leaving.",
        "flag": "village_intro",
        "requires": [
          "trail_clear"
        ]
      },
      "b": {
        "title": "Smith Rowan",
        "text": "Choose your gift: a blade adds 2 attack; a charm adds 4 spirit. Pick the one that suits your style.",
        "flag": "gear",
        "requires": [
          "village_intro"
        ],
        "choice": "gear"
      },
      "c": {
        "title": "Lantern seller",
        "text": "For 4 coins: an ember ring reduces heavy hits. Earn coins by helping people, not by grinding.",
        "flag": "ring",
        "requires": [
          "village_intro"
        ],
        "choice": "shop"
      },
      "d": {
        "title": "Mina",
        "text": "Mina: You found my kite! Please take these coins.",
        "flag": "kite_return",
        "requires": [
          "kite_found"
        ],
        "coins": 4,
        "xp": 4,
        "locked": "Mina: My kite is somewhere in the orchard near the mill."
      },
      "e": {
        "title": "Mayor’s supply chest",
        "text": "A warm meal and provisions for the forest. The northern gate is open.",
        "flag": "village_done",
        "requires": [
          "grain",
          "gear",
          "seed_sent"
        ],
        "xp": 6,
        "coins": 3,
        "reward": "Sera: Thank you. The village will have enough bread."
      },
      "H": {
        "title": "Village inn",
        "text": "Sit by the hearth.",
        "flag": "",
        "requires": [],
        "rest": true
      },
      "f": {
        "title": "Market notice",
        "text": "Flour from the orchard opens the northern road. Rest freely at an inn; travel roads to avoid grass ambushes.",
        "flag": "",
        "requires": []
      }
    },
    "doors": {
      "<": {
        "title": "Back to trail",
        "target": "trailhead",
        "spawn": [
          17,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "Orchard lane",
        "target": "orchard",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "village_intro"
        ]
      },
      "^": {
        "title": "North to forest",
        "target": "forest",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "village_done"
        ]
      },
      "g": {
        "title": "Granary",
        "target": "granary",
        "spawn": [
          2,
          2
        ],
        "requires": [
          "village_intro"
        ]
      }
    }
  },
  "orchard": {
    "name": "Windmill Orchard",
    "zone": 2,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T........~~.,,,..TTT",
      "T..i.d...~~.,,,..TTT",
      "T....=.e.~~....a.TTT",
      "T....=.======..=...T",
      "T<@========b=======T",
      "T........~~..=.=,,.T",
      "T..TTTT..~~..f.=,,.T",
      "T..TTTTg.~~....c,,.T",
      "T..TTTT..~~.....h..T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Mill flour",
        "text": "The repaired mill has enough flour for everyone. Take the sack back to Sera.",
        "flag": "grain",
        "requires": [
          "mill_open",
          "orchard_safe",
          "axle_found",
          "axle_ready"
        ],
        "xp": 4
      },
      "b": {
        "title": "Bristle Boar",
        "text": "The boar braces for a heavy charge. Guard the charge and its shell opens; Spark is weak against the shell.",
        "flag": "orchard_safe",
        "requires": [
          "village_intro"
        ],
        "battle": "boar",
        "reward": "The boar retreats into the orchard. The mill path is safe."
      },
      "c": {
        "title": "Paper kite",
        "text": "Mina’s missing kite is tangled in a branch. You carefully free it.",
        "flag": "kite_found",
        "requires": [],
        "coins": 1
      },
      "d": {
        "title": "Mill instructions",
        "text": "Mill chart: the west level is twice the middle. The east level is one higher than west. Dials cycle 0–3, but compare their displayed levels without wrap-around.",
        "flag": "",
        "requires": []
      },
      "e": {
        "title": "West sluice (+west,+middle)",
        "text": "West sluice (+west,+middle).",
        "flag": "",
        "requires": [],
        "puzzle": "mill",
        "step": 0
      },
      "f": {
        "title": "East brake (+middle,+east)",
        "text": "East brake (+middle,+east).",
        "flag": "",
        "requires": [],
        "puzzle": "mill",
        "step": 1
      },
      "g": {
        "title": "Tailrace (+east)",
        "text": "Tailrace (+east).",
        "flag": "",
        "requires": [],
        "puzzle": "mill",
        "step": 2
      },
      "i": {
        "title": "Bridge rope",
        "text": "A coil of strong rope was left by Pella. Take it if you want to help Ivo repair his nursery bridge.",
        "flag": "rope",
        "requires": [
          "axle_ready"
        ],
        "xp": 2
      }
    },
    "doors": {
      "<": {
        "title": "Back to market",
        "target": "village",
        "spawn": [
          17,
          5
        ],
        "requires": []
      },
      "h": {
        "title": "Seed cellar",
        "target": "cellar",
        "spawn": [
          2,
          3
        ],
        "requires": [
          "grain"
        ]
      }
    }
  },
  "forest": {
    "name": "Bramble Wood",
    "zone": 3,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T.............TT...T",
      "T......d,,,...TT.g.T",
      "T....TT=,,,.b....=.T",
      "T....TT=.........=.T",
      "T<@=a===========H=>T",
      "T..~~~....=TTT.=...T",
      "T..~~~....eTTT.f...T",
      "T...c.....=...,,,k.T",
      "T........h....,i,j.T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Cartographer Ivo",
        "text": "The Fox blocks a trail; a second way is hidden in the old stone riddle. Ivo has heard only the first part.",
        "flag": "forest_intro",
        "requires": [
          "village_done"
        ]
      },
      "b": {
        "title": "Thorn Fox",
        "text": "The fox darts before a heavy pounce; Guard opens a chance to hit. A puzzle route is also available.",
        "flag": "forest_pass",
        "requires": [
          "forest_intro"
        ],
        "battle": "fox",
        "reward": "The fox steps aside. You may cross the wood."
      },
      "c": {
        "title": "Trail riddle",
        "text": "A woodcutter remembers this: Root closes the trail. A second witness is beyond the refuge.",
        "flag": "forest_clue",
        "requires": [
          "forest_intro"
        ]
      },
      "d": {
        "title": "Seed stone",
        "text": "Seed stone.",
        "flag": "",
        "requires": [],
        "puzzle": "forest",
        "step": 0
      },
      "e": {
        "title": "Root stone",
        "text": "Root stone.",
        "flag": "",
        "requires": [],
        "puzzle": "forest",
        "step": 1
      },
      "f": {
        "title": "Leaf stone",
        "text": "Leaf stone.",
        "flag": "",
        "requires": [],
        "puzzle": "forest",
        "step": 2
      },
      "g": {
        "title": "Lost traveler",
        "text": "A dusk bat has trapped a traveler. Will you help?",
        "flag": "traveler_rescued",
        "requires": [
          "forest_intro"
        ],
        "battle": "duskbat",
        "reward": "The traveler gives coins and shows you the southern shortcut to the Fog Grove.",
        "coins": 3,
        "xp": 2
      },
      "H": {
        "title": "Forest refuge",
        "text": "A warm fire under the trees.",
        "flag": "",
        "requires": [],
        "rest": true
      },
      "h": {
        "title": "Woodpecker keeper",
        "text": "Keeper: Leaf must precede Seed. Only one order fits both accounts. The stones bear symbols, not numbers.",
        "flag": "forest_witness",
        "requires": [
          "forest_clue"
        ]
      },
      "i": {
        "title": "Broken nursery bridge",
        "text": "The rope fits the missing rail. Ivo’s nursery can now be reached by a shorter dry path.",
        "flag": "bridge_repaired",
        "requires": [
          "rope",
          "forest_intro"
        ],
        "xp": 4,
        "coins": 2
      }
    },
    "doors": {
      "<": {
        "title": "Back to market",
        "target": "village",
        "spawn": [
          10,
          2
        ],
        "requires": []
      },
      ">": {
        "title": "To Fog Grove",
        "target": "fog_grove",
        "spawn": [
          2,
          3
        ],
        "requires": [
          "forest_pass"
        ]
      },
      "j": {
        "title": "Traveler’s shortcut",
        "target": "fog_grove",
        "spawn": [
          10,
          10
        ],
        "requires": [
          "forest_pass",
          "traveler_rescued"
        ]
      },
      "k": {
        "title": "Repaired nursery bridge",
        "target": "fog_grove",
        "spawn": [
          14,
          10
        ],
        "requires": [
          "bridge_repaired",
          "forest_pass"
        ]
      }
    }
  },
  "marsh": {
    "name": "Reedwater Ford",
    "zone": 3,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T......~~~...~~.,,.T",
      "T......~~~.c.~~.,,.T",
      "T...a..~~~.=.~~.f..T",
      "T...=..~~~.=.~~.=..T",
      "T<@========e======>T",
      "T.....=~~~...~~=...T",
      "T.,,,.=~~~...~~=.g.T",
      "T.,,,.b~~~...~~d.P.T",
      "T......~~~...~~....T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Ferryman Nia",
        "text": "Nia: ferry weights are 3, 5, 7, 9. Load exactly 12 on two stones. Reed is carried, Moon is left behind. Tap a stone to add or remove it.",
        "flag": "marsh_intro",
        "requires": [
          "forest_pass"
        ]
      },
      "b": {
        "title": "Wave (3)",
        "text": "Wave (3).",
        "flag": "",
        "requires": [],
        "puzzle": "tide",
        "step": 0
      },
      "c": {
        "title": "Reed (5)",
        "text": "Reed (5).",
        "flag": "",
        "requires": [],
        "puzzle": "tide",
        "step": 1
      },
      "d": {
        "title": "Moon (9)",
        "text": "Moon (9).",
        "flag": "",
        "requires": [],
        "puzzle": "tide",
        "step": 2
      },
      "e": {
        "title": "Reed Wisp",
        "text": "The Reed Wisp reflects Sparks. Strike is reliable; Guard when it swells before a heavy wave.",
        "flag": "reed_clear",
        "requires": [
          "marsh_intro"
        ],
        "battle": "wisp",
        "reward": "The wisp drifts away. The ferry rope is free."
      },
      "f": {
        "title": "Ferry bell",
        "text": "The calm gate and free rope let Nia carry you onward.",
        "flag": "ferry_ready",
        "requires": [
          "tide_gate",
          "reed_clear"
        ],
        "xp": 7,
        "coins": 2
      },
      "P": {
        "title": "Marsh tea",
        "text": "Restorative flask.",
        "flag": "",
        "requires": [],
        "flask": true
      },
      "g": {
        "title": "Heron (7)",
        "text": "Heron (7).",
        "flag": "",
        "requires": [],
        "puzzle": "tide",
        "step": 3
      }
    },
    "doors": {
      "<": {
        "title": "Back to Fog Grove",
        "target": "fog_grove",
        "spawn": [
          14,
          10
        ],
        "requires": []
      },
      ">": {
        "title": "Floodgate works",
        "target": "lockworks",
        "spawn": [
          2,
          2
        ],
        "requires": [
          "ferry_ready"
        ]
      }
    }
  },
  "ruin_gate": {
    "name": "Ember Ruins",
    "zone": 4,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T..............=...T",
      "T......b.......d.h.T",
      "T.....TTT....~~~...T",
      "T.....TTT....~~~...T",
      "T<@=a=======f=====>T",
      "T....=...T=...TT=..T",
      "T....=...T=...TT=..T",
      "T.g..H....c.....e..T",
      "T..................T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Archivist Lio",
        "text": "Lio: align the three mirrors to the sunrise. A rubbing records their directions, and a brass diagram tells which mirrors turn together.",
        "flag": "ruin_intro",
        "requires": [
          "ferry_ready"
        ]
      },
      "b": {
        "title": "Ash mirror",
        "text": "Ash mirror.",
        "flag": "",
        "requires": [],
        "puzzle": "ruin",
        "step": 0
      },
      "c": {
        "title": "Ember mirror",
        "text": "Ember mirror.",
        "flag": "",
        "requires": [],
        "puzzle": "ruin",
        "step": 1
      },
      "d": {
        "title": "Flame mirror",
        "text": "Flame mirror.",
        "flag": "",
        "requires": [],
        "puzzle": "ruin",
        "step": 2
      },
      "e": {
        "title": "Forgotten brazier",
        "text": "You relight a forgotten brazier. The archivist rewards your curiosity.",
        "flag": "brazier",
        "requires": [
          "ruin_intro"
        ],
        "xp": 3,
        "coins": 2
      },
      "H": {
        "title": "Ruins camp",
        "text": "Rest before the sentinel.",
        "flag": "",
        "requires": [],
        "rest": true
      },
      "f": {
        "title": "Wall carving",
        "text": "The Sentinel’s ward closes against attacks. Guard its glowing charge, then exploit the opening with Spark.",
        "flag": "",
        "requires": []
      },
      "g": {
        "title": "Mirror rubbing",
        "text": "The rising sun reaches East, South, then North. Directions cycle North, East, South, West.",
        "flag": "mirror_rubbing",
        "requires": [
          "ruin_intro"
        ]
      },
      "h": {
        "title": "Brass diagram",
        "text": "Ash rotates the first and second mirrors; Ember the second and third; Flame the third. Read the current directions after a touch.",
        "flag": "mirror_diagram",
        "requires": [
          "ruin_intro"
        ]
      }
    },
    "doors": {
      "<": {
        "title": "Back to tower",
        "target": "lighthouse",
        "spawn": [
          10,
          13
        ],
        "requires": []
      },
      ">": {
        "title": "Inner sanctum",
        "target": "sanctum",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "ruin_open"
        ]
      }
    }
  },
  "sanctum": {
    "name": "Sentinel Court",
    "zone": 4,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T......~~~~~~TT....T",
      "T......~~~~~~TT....T",
      "T......~~~~~~..b...T",
      "T..............=...T",
      "T<@======a========>T",
      "T....=.........=...T",
      "T....H.~~~~~~..=...T",
      "T......~~~~~~..c.g.T",
      "T......~~~~~~......T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Ember Sentinel",
        "text": "The sentinel’s stone ward turns away attacks. Guard a charged blow to open it, then use your strongest spell.",
        "flag": "sentinel_clear",
        "requires": [
          "ruin_open"
        ],
        "battle": "sentinel",
        "reward": "The sentinel kneels. Beyond it rests the Wyrm’s secret."
      },
      "b": {
        "title": "Ember archive",
        "text": "Lio: the archive records how the Wyrm draws heat into its horns. Guard a charged blow to open its ward. The Ember Ward is inside the echo archive.",
        "flag": "ruin_done",
        "requires": [
          "sentinel_clear"
        ],
        "xp": 8,
        "coins": 3
      },
      "c": {
        "title": "Memory shard",
        "text": "You discover a small carving of Hearthwick before the Wyrm. Its story will be remembered.",
        "flag": "memory",
        "requires": [
          "sentinel_clear"
        ],
        "xp": 3,
        "coins": 2
      },
      "H": {
        "title": "Sentinel bench",
        "text": "A safe place to renew.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to ruins",
        "target": "ruin_gate",
        "spawn": [
          17,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "High ridge",
        "target": "ridge",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "ruin_done",
          "ward"
        ]
      },
      "g": {
        "title": "Echo archive",
        "target": "vault",
        "spawn": [
          2,
          3
        ],
        "requires": [
          "ruin_done"
        ]
      }
    }
  },
  "ridge": {
    "name": "High Ridge",
    "zone": 5,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T....TTT.....TTT...T",
      "T....TTT.....TTT...T",
      "T..........b....P..T",
      "T..........=....=..T",
      "T<@=a=============>T",
      "T......=.~~~.,=....T",
      "T......H.~~~.,=....T",
      "T....,,..~~~..c....T",
      "T....,,............T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Ranger Ada",
        "text": "Ada: Your Ember Ward softens heavy hits, but only Guard opens a charged foe. The Wyrm changes its ward in the second phase. Meet the ridge keeper.",
        "flag": "prepared",
        "requires": [
          "ruin_done"
        ],
        "xp": 4
      },
      "b": {
        "title": "Ash Hawk",
        "text": "A hawk circles the ridge. Defeat it for a reserve of coins, or take the marked safe road.",
        "flag": "hawk",
        "requires": [
          "prepared"
        ],
        "battle": "hawk",
        "coins": 3,
        "reward": "The hawk gives the path back to you."
      },
      "c": {
        "title": "High ridge cairn",
        "text": "A cairn looks toward Hearthwick. You remember why the road matters.",
        "flag": "cairn",
        "requires": [
          "prepared"
        ],
        "xp": 3
      },
      "H": {
        "title": "Ranger fire",
        "text": "Rest before the final fight.",
        "flag": "",
        "requires": [],
        "rest": true
      },
      "P": {
        "title": "Ridge tea",
        "text": "One restorative flask.",
        "flag": "",
        "requires": [],
        "flask": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to sanctum",
        "target": "sanctum",
        "spawn": [
          17,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "Wind switchback",
        "target": "switchback",
        "spawn": [
          2,
          3
        ],
        "requires": [
          "prepared"
        ]
      }
    }
  },
  "cavern": {
    "name": "Wyrm’s Cave",
    "zone": 5,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T......TTTTTTT.....T",
      "T......TTTTTTT.....T",
      "T....d.TTTTTTT.....T",
      "T....=.............T",
      "T<@=======C=======>T",
      "T...=..............T",
      "T...H..~~~~~~~.....T",
      "T......~~~~~~~.....T",
      "T......~~~~~~~.....T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "C": {
        "title": "Cinder Wyrm",
        "text": "The Wyrm waits where the road ends.",
        "flag": "won",
        "requires": [
          "prepared",
          "hall_done",
          "ward"
        ],
        "battle": "wyrm",
        "boss": true,
        "reward": "The Cinder Wyrm is ash. The road is open. Return to Hearthwick."
      },
      "d": {
        "title": "Cave inscription",
        "text": "When the horns glow, Guard opens the ward. Strike restores one spirit. Spark costs four. In phase two a guarded charge makes the Wyrm vulnerable again.",
        "flag": "",
        "requires": []
      },
      "H": {
        "title": "Sheltered fire",
        "text": "Rest before facing the Wyrm.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to approach",
        "target": "antechamber",
        "spawn": [
          19,
          8
        ],
        "requires": []
      },
      ">": {
        "title": "Road to Hearthwick",
        "target": "epilogue",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "won"
        ]
      }
    }
  },
  "epilogue": {
    "name": "Hearthwick Dawn",
    "zone": 5,
    "spawn": [
      2,
      5
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T.TTT..........TTTTT",
      "T.TTT..........TTTTT",
      "T..........b.......T",
      "T..........=.......T",
      "T<@===a===========>T",
      "T....=.........=...T",
      "T....H.........c...T",
      "T..................T",
      "T..................T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Mayor Sera",
        "text": "Your courage has opened the road. The village welcomes you home. There is bread, warmth and a new dawn. Thank you.",
        "flag": "epilogue",
        "requires": [
          "won"
        ],
        "xp": 0
      },
      "b": {
        "title": "Old Ferrin",
        "text": "You learned more than magic: to choose, show care and stand against fear. The road will remember.",
        "flag": "farewell",
        "requires": [
          "won"
        ]
      },
      "c": {
        "title": "Mina",
        "text": "Come back whenever you like. The world is warmer with you in it.",
        "flag": "dawn",
        "requires": [
          "won"
        ]
      },
      "H": {
        "title": "Village inn",
        "text": "Rest by the hearth.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to cave",
        "target": "cavern",
        "spawn": [
          17,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "Explore market",
        "target": "village",
        "spawn": [
          17,
          5
        ],
        "requires": [
          "epilogue"
        ]
      }
    }
  },
  "granary": {
    "name": "Hearthwick granary",
    "zone": 2,
    "spawn": [
      2,
      2
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTT",
      "T......TTT.......T",
      "T<@..a.TTT..b....T",
      "T..=...TTT...=.c.T",
      "T..=======f..=...T",
      "TTT=TTTTT=TTT=TTTT",
      "TTT=TTTTT=TTT=TTTT",
      "T..=...TT=====...T",
      "T..===========...T",
      "T.H..d.TTT..e...>T",
      "T......TTT.......T",
      "TTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Miller Orin",
        "text": "The mill has no axle pin. Look in the old store. The ledger was torn, but two notes say where the spare belongs.",
        "flag": "granary_intro",
        "requires": [
          "village_intro"
        ]
      },
      "b": {
        "title": "Inventory list",
        "text": "A spare axle fits a round socket, not the square or forked one.",
        "flag": "axle_clue_a",
        "requires": [
          "granary_intro"
        ]
      },
      "c": {
        "title": "Store mark",
        "text": "The round socket has a copper tag. Cloth and wood tags mark other tools.",
        "flag": "axle_clue_b",
        "requires": [
          "granary_intro"
        ]
      },
      "d": {
        "title": "Cloth-tagged pin",
        "text": "Cloth-tagged pin.",
        "flag": "",
        "requires": [],
        "puzzle": "axle",
        "step": 0
      },
      "e": {
        "title": "Copper-tagged pin",
        "text": "Copper-tagged pin.",
        "flag": "",
        "requires": [],
        "puzzle": "axle",
        "step": 1
      },
      "f": {
        "title": "Wood-tagged pin",
        "text": "Wood-tagged pin.",
        "flag": "",
        "requires": [],
        "puzzle": "axle",
        "step": 2
      },
      "H": {
        "title": "Miller’s bench",
        "text": "Rest here.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Market lane",
        "target": "village",
        "spawn": [
          3,
          3
        ],
        "requires": []
      },
      ">": {
        "title": "Mill workshop",
        "target": "workshop",
        "spawn": [
          2,
          1
        ],
        "requires": [
          "axle_found"
        ]
      }
    }
  },
  "cellar": {
    "name": "Seed cellar",
    "zone": 2,
    "spawn": [
      2,
      3
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTT",
      "TTTTTTTTTTTTTTTTT",
      "T.....TTTTT.....T",
      "T<@=a.TTTTT.b=..T",
      "T..=..TTTTT..=g.T",
      "T..=..TTTTT..=..T",
      "TTT===========TTT",
      "TTT=TTT.e.TTT=TTT",
      "T..=..TTTTT..=..T",
      "T..=d=========c.T",
      "T.....TTTTT.f...T",
      "T.H...TTTTT.....T",
      "TTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Seed steward",
        "text": "Before the flour leaves, we need seed for next year. Restore the lock, then choose whether to send seed to the village or to the forest nursery.",
        "flag": "cellar_intro",
        "requires": [
          "grain"
        ]
      },
      "b": {
        "title": "Reserve note",
        "text": "There are four bins, two must stay sealed. The two bins with seeds follow the rule: one blue and one gold, not the marked spoiled bin.",
        "flag": "seed_clue",
        "requires": [
          "cellar_intro"
        ]
      },
      "c": {
        "title": "Blue bag",
        "text": "Blue bag.",
        "flag": "",
        "requires": [],
        "puzzle": "seed",
        "step": 0
      },
      "d": {
        "title": "Gold jar",
        "text": "Gold jar.",
        "flag": "",
        "requires": [],
        "puzzle": "seed",
        "step": 1
      },
      "e": {
        "title": "Spoiled blue jar",
        "text": "Spoiled blue jar.",
        "flag": "",
        "requires": [],
        "puzzle": "seed",
        "step": 2
      },
      "H": {
        "title": "Seed shelf",
        "text": "A sheltered rest.",
        "flag": "",
        "requires": [],
        "rest": true
      },
      "f": {
        "title": "Gold bag (damp)",
        "text": "Gold bag (damp).",
        "flag": "",
        "requires": [],
        "puzzle": "seed",
        "step": 3
      },
      "g": {
        "title": "Reserve ledger",
        "text": "Send the seeds to Hearthwick for flour reserves, or to Ivo’s forest nursery. Both are useful.",
        "flag": "seed_sent",
        "requires": [
          "seed_ready"
        ],
        "choice": "seed"
      }
    },
    "doors": {
      "<": {
        "title": "Back to orchard",
        "target": "orchard",
        "spawn": [
          16,
          5
        ],
        "requires": []
      }
    }
  },
  "fog_grove": {
    "name": "Fog Grove",
    "zone": 3,
    "spawn": [
      2,
      3
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTT",
      "T......TTT......T",
      "T....a.TTT.b....T",
      "T<@=...TTT..=.f.T",
      "T..=...TTT..=...T",
      "TTT=TTT...TT=TTTT",
      "TTT==========TTTT",
      "TTT=TTT.e.TT=TTTT",
      "TTT=TTT...TT=TTTT",
      "T..=...TTT..=...T",
      "T..==c=======..>T",
      "T.H....TTT.g.di.T",
      "T......TTT......T",
      "TTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Bell keeper",
        "text": "Fog has hidden the reed road. Match a trail token to the bells. The keeper of each bell tells you only part of the rule.",
        "flag": "fog_intro",
        "requires": [
          "forest_pass"
        ]
      },
      "b": {
        "title": "North bell",
        "text": "The token must have a leaf, not a star.",
        "flag": "fog_north",
        "requires": [
          "fog_intro"
        ]
      },
      "c": {
        "title": "South bell",
        "text": "The token must be silver; wooden ones belong to the forest.",
        "flag": "fog_south",
        "requires": [
          "fog_intro"
        ]
      },
      "d": {
        "title": "Silver leaf",
        "text": "Silver leaf.",
        "flag": "",
        "requires": [],
        "puzzle": "fog",
        "step": 1
      },
      "e": {
        "title": "Wooden leaf",
        "text": "Wooden leaf.",
        "flag": "",
        "requires": [],
        "puzzle": "fog",
        "step": 0
      },
      "f": {
        "title": "Silver star",
        "text": "Silver star.",
        "flag": "",
        "requires": [],
        "puzzle": "fog",
        "step": 2
      },
      "H": {
        "title": "Forest shelter",
        "text": "Rest here.",
        "flag": "",
        "requires": [],
        "rest": true
      },
      "g": {
        "title": "Nursery keeper",
        "text": "The young trees will shade this grove. Take a few ember seeds for the road.",
        "flag": "nursery",
        "requires": [
          "fog_intro",
          "seed_forest"
        ],
        "xp": 7,
        "coins": 3,
        "locked": "Nursery: We could plant a reserve of orchard seeds."
      },
      "i": {
        "title": "Nursery cache",
        "text": "Ivo thanks you for making the dry trail safe. A small reserve of coins lets you buy the ember ring on the return road.",
        "flag": "bridge_cache",
        "requires": [
          "bridge_repaired"
        ],
        "xp": 3,
        "coins": 3
      }
    },
    "doors": {
      "<": {
        "title": "Back to wood",
        "target": "forest",
        "spawn": [
          17,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "Reedwater Ford",
        "target": "marsh",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "fog_clear"
        ]
      }
    }
  },
  "lockworks": {
    "name": "Floodgate works",
    "zone": 3,
    "spawn": [
      2,
      2
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTTT",
      "T......T.....T......T",
      "T<@=.a.T..b..T..c=..T",
      "T..=...T.....T...=..T",
      "TTT===============TTT",
      "TTT=TTTTTT=TTTTTT=TTT",
      "T..=...T..=..T...=..T",
      "T.H=d=============f>T",
      "T......T..e..T......T",
      "TTTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Lock keeper",
        "text": "Three lamps tell you which gates are safe. All must be lit together. Switch A flips two left lamps; B flips right; C flips middle and right.",
        "flag": "lock_intro",
        "requires": [
          "tide_gate",
          "reed_clear"
        ]
      },
      "b": {
        "title": "Lever A",
        "text": "Lever A.",
        "flag": "",
        "requires": [],
        "puzzle": "lock",
        "step": 0
      },
      "c": {
        "title": "Lever B",
        "text": "Lever B.",
        "flag": "",
        "requires": [],
        "puzzle": "lock",
        "step": 1
      },
      "d": {
        "title": "Lever C",
        "text": "Lever C.",
        "flag": "",
        "requires": [],
        "puzzle": "lock",
        "step": 2
      },
      "e": {
        "title": "Iron clam",
        "text": "Its shell conducts Spark poorly. Use Strike, and guard the heavy clap.",
        "flag": "clam_clear",
        "requires": [
          "lock_open"
        ],
        "battle": "clam",
        "xp": 3,
        "coins": 0,
        "reward": "Iron clam: the path is clear. You can carry on."
      },
      "f": {
        "title": "East gate",
        "text": "The gates are lit; the clam is gone.",
        "flag": "locks_done",
        "requires": [
          "clam_clear"
        ],
        "xp": 5
      },
      "H": {
        "title": "Lock refuge",
        "text": "Rest.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to ford",
        "target": "marsh",
        "spawn": [
          16,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "Tidal pump house",
        "target": "pump_house",
        "spawn": [
          2,
          1
        ],
        "requires": [
          "locks_done"
        ]
      }
    }
  },
  "lighthouse": {
    "name": "Lantern tower",
    "zone": 3,
    "spawn": [
      2,
      4
    ],
    "rows": [
      "TTTTTTTTTTTTTTT",
      "T......T......T",
      "T...a..T..b...T",
      "T<.=...T...=..T",
      "T.@=...T...=..T",
      "TTT=TTTTTTT=TTT",
      "T..=...T...=..T",
      "T..=========..T",
      "T.H=.c.T..d...T",
      "T..=...T..=...T",
      "TTT=TTTTTT=TTTT",
      "TTT=......=.TTT",
      "TTT========.TTT",
      "TTT.e...f...TTT",
      "TTT........>TTT",
      "TTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Tower log",
        "text": "The beacon has four signals. The red flame ends the signal; the green lantern lights immediately before blue. Find the remaining clue.",
        "flag": "light_intro",
        "requires": [
          "locks_done"
        ]
      },
      "b": {
        "title": "Bell diary",
        "text": "The white lantern is first; red is last. No signal is repeated.",
        "flag": "light_clue",
        "requires": [
          "light_intro"
        ]
      },
      "c": {
        "title": "Blue lantern",
        "text": "Blue lantern.",
        "flag": "",
        "requires": [],
        "puzzle": "signal",
        "step": 0
      },
      "d": {
        "title": "Red lantern",
        "text": "Red lantern.",
        "flag": "",
        "requires": [],
        "puzzle": "signal",
        "step": 1
      },
      "e": {
        "title": "White lantern",
        "text": "White lantern.",
        "flag": "",
        "requires": [],
        "puzzle": "signal",
        "step": 2
      },
      "f": {
        "title": "Green lantern",
        "text": "Green lantern.",
        "flag": "",
        "requires": [],
        "puzzle": "signal",
        "step": 3
      },
      "H": {
        "title": "Tower cot",
        "text": "Rest.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to pumps",
        "target": "pump_house",
        "spawn": [
          14,
          9
        ],
        "requires": []
      },
      ">": {
        "title": "Ember Ruins",
        "target": "ruin_gate",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "signal_done"
        ]
      }
    }
  },
  "vault": {
    "name": "Echo archive",
    "zone": 4,
    "spawn": [
      2,
      3
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTT",
      "T.....TT.....T.....T",
      "T...a.TT..b..T..c..T",
      "T<@=..TT.....T..=..T",
      "T..=..TT..=..T..=..T",
      "T..=..TTTT=TTT..=..T",
      "TTT======g=======TTT",
      "TTT=TTTTTT=TTTTT=TTT",
      "T..=..TT..=..T..=h.T",
      "T.H=d============.>T",
      "T.....TT..e..T..f..T",
      "T.....TT.....T.....T",
      "TTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Keeper’s echo",
        "text": "The archive ward fits a missing seal. The three fragments were catalogued by two witnesses. Read their accounts before choosing.",
        "flag": "vault_intro",
        "requires": [
          "sentinel_clear"
        ]
      },
      "b": {
        "title": "Catalog page",
        "text": "The original seal pictured a flame, not a moon.",
        "flag": "vault_clue_a",
        "requires": [
          "vault_intro"
        ]
      },
      "c": {
        "title": "Restorer’s account",
        "text": "The original was cut from dark stone, not polished brass.",
        "flag": "vault_clue_b",
        "requires": [
          "vault_intro"
        ]
      },
      "d": {
        "title": "Brass flame",
        "text": "Brass flame.",
        "flag": "",
        "requires": [],
        "puzzle": "seal",
        "step": 0
      },
      "e": {
        "title": "Stone moon",
        "text": "Stone moon.",
        "flag": "",
        "requires": [],
        "puzzle": "seal",
        "step": 1
      },
      "f": {
        "title": "Stone flame",
        "text": "Stone flame.",
        "flag": "",
        "requires": [],
        "puzzle": "seal",
        "step": 2
      },
      "g": {
        "title": "Echo guardian",
        "text": "Its ward reflects Sparks until a heavy blow is guarded. Then the opening is real.",
        "flag": "echo_clear",
        "requires": [
          "seal_found"
        ],
        "battle": "echo",
        "xp": 4,
        "coins": 0,
        "reward": "Echo guardian: the path is clear. You can carry on."
      },
      "h": {
        "title": "Ember ward",
        "text": "The true seal releases an Ember Ward. It softens heavy blows; Guard still matters.",
        "flag": "ward",
        "requires": [
          "echo_clear"
        ],
        "xp": 5
      },
      "H": {
        "title": "Archive alcove",
        "text": "Rest.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Sentinel court",
        "target": "sanctum",
        "spawn": [
          17,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "Hall of memories",
        "target": "memory_hall",
        "spawn": [
          2,
          1
        ],
        "requires": [
          "ward"
        ]
      }
    }
  },
  "switchback": {
    "name": "Wind switchback",
    "zone": 5,
    "spawn": [
      2,
      3
    ],
    "rows": [
      "TTTTTTTTTTTTTTTT",
      "T.....TTTT.....T",
      "T...a.TTTT..b..T",
      "T<@=..TTTT..=..T",
      "T..=..TTTT..=..T",
      "TTT=TTTTTTTT=TTT",
      "T..=..TTTT..=..T",
      "T..==========..T",
      "T.H=c.TTTT.=d..T",
      "T..=..TTTT.=...T",
      "TTT=TTTTTTT=TTTT",
      "TTT=.......=TTTT",
      "TTT==e====f=TTTT",
      "TTTT.......>TTTT",
      "TTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Ridge keeper",
        "text": "The bridge counterweights must total 11 with precisely two crates. One must be the light 4-weight crate.",
        "flag": "ridge_intro",
        "requires": [
          "prepared"
        ]
      },
      "b": {
        "title": "Four weight",
        "text": "Four weight.",
        "flag": "",
        "requires": [],
        "puzzle": "ridge_load",
        "step": 0
      },
      "c": {
        "title": "Seven weight",
        "text": "Seven weight.",
        "flag": "",
        "requires": [],
        "puzzle": "ridge_load",
        "step": 1
      },
      "d": {
        "title": "Six weight",
        "text": "Six weight.",
        "flag": "",
        "requires": [],
        "puzzle": "ridge_load",
        "step": 2
      },
      "e": {
        "title": "Five weight",
        "text": "Five weight.",
        "flag": "",
        "requires": [],
        "puzzle": "ridge_load",
        "step": 3
      },
      "f": {
        "title": "Gale sprite",
        "text": "Guard when it gathers wind; a Strike during the calm steadies your spirit.",
        "flag": "gale_clear",
        "requires": [
          "ridge_balanced"
        ],
        "battle": "gale",
        "xp": 4,
        "coins": 0,
        "reward": "Gale sprite: the path is clear. You can carry on."
      },
      "H": {
        "title": "Keeper’s fire",
        "text": "Rest.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to ridge",
        "target": "ridge",
        "spawn": [
          16,
          5
        ],
        "requires": []
      },
      ">": {
        "title": "Wyrm approach",
        "target": "antechamber",
        "spawn": [
          2,
          4
        ],
        "requires": [
          "gale_clear"
        ]
      }
    }
  },
  "antechamber": {
    "name": "Under the mountain",
    "zone": 5,
    "spawn": [
      2,
      4
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTTTTTTT",
      "T......T......T......T",
      "T....a.T..b...T...d..T",
      "T<.=...T......T...=..T",
      "T.@=...T..=...T...=..T",
      "TTT================TTT",
      "TTT=TTTTTT=TTTTTTT=TTT",
      "T..=...T..=...T...=..T",
      "T..========c=======.>T",
      "T......T.H....T...e..T",
      "T......T......T......T",
      "TTTTTTTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Ancient mural",
        "text": "This hall rehearses the Wyrm’s rules: one shadow punishes Sparks, the next punishes reckless attacks. Rest before the final approach.",
        "flag": "hall_intro",
        "requires": [
          "gale_clear"
        ]
      },
      "b": {
        "title": "Glass shade",
        "text": "A bright mirror reflects Spark. Strike instead. A restored spirit reserve will matter later.",
        "flag": "shade_clear",
        "requires": [
          "hall_intro"
        ],
        "battle": "glass",
        "xp": 3,
        "coins": 0,
        "reward": "Glass shade: the path is clear. You can carry on."
      },
      "c": {
        "title": "Cinder guardian",
        "text": "A charged strike closes its defenses. Guard the charge, then use the opening.",
        "flag": "guardian_clear",
        "requires": [
          "shade_clear"
        ],
        "battle": "guardian",
        "xp": 3,
        "coins": 0,
        "reward": "Cinder guardian: the path is clear. You can carry on."
      },
      "d": {
        "title": "Ward inscription",
        "text": "A guarded heavy blow opens the ward. Strike restores one spirit; Guard restores three. Spend Spark while the enemy is exposed.",
        "flag": "hall_clue",
        "requires": [
          "hall_intro"
        ]
      },
      "e": {
        "title": "Final gate",
        "text": "Both guardians have fallen. The Wyrm waits ahead.",
        "flag": "hall_done",
        "requires": [
          "guardian_clear",
          "hall_clue"
        ],
        "xp": 6
      },
      "H": {
        "title": "Sheltered camp",
        "text": "Rest.",
        "flag": "",
        "requires": [],
        "rest": true
      }
    },
    "doors": {
      "<": {
        "title": "Back to switchback",
        "target": "switchback",
        "spawn": [
          10,
          13
        ],
        "requires": []
      },
      ">": {
        "title": "Cinder Wyrm",
        "target": "cavern",
        "spawn": [
          2,
          5
        ],
        "requires": [
          "hall_done"
        ]
      }
    }
  },
  "workshop": {
    "name": "Mill workshop",
    "zone": 2,
    "spawn": [
      2,
      1
    ],
    "rows": [
      "TTTTTTTTTTTTTTT",
      "T<@a..........T",
      "T..TT....TT...T",
      "T.....T.......T",
      "T.....T.......T",
      "T..T.....T....T",
      "T..T.....T....T",
      "T.............T",
      "T..TT...TT....T",
      "T.r.........c.T",
      "TTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Woodwright Pella",
        "text": "The axle needs two counterweight crates. Push, never pull. Gold sockets mark the floor; use Pause, Reset crates or the crank if stuck.",
        "flag": "workshop_intro",
        "requires": [
          "axle_found"
        ]
      },
      "r": {
        "title": "Reset crank",
        "text": "Reset the two crates to their marked positions.",
        "flag": "",
        "requires": [],
        "puzzle": "workshop",
        "reset": true,
        "step": 0
      },
      "c": {
        "title": "Fitted axle",
        "text": "Both counterweights fit; the axle is now ready for the mill. Pella: A little care saves days of repair.",
        "flag": "axle_ready",
        "requires": [
          "workshop_done"
        ],
        "xp": 5
      }
    },
    "doors": {
      "<": {
        "title": "Back to granary",
        "target": "granary",
        "spawn": [
          13,
          8
        ],
        "requires": []
      }
    },
    "push": "workshop"
  },
  "pump_house": {
    "name": "Tidal pump house",
    "zone": 3,
    "spawn": [
      2,
      1
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTT",
      "T<@a............T",
      "T..TT..T..TT....T",
      "T......T........T",
      "T......T........T",
      "T..T......T.....T",
      "T..T......T.....T",
      "T...............T",
      "T...........TT..T",
      "T..TT...........T",
      "T.r...........c>T",
      "TTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Pumpwright Seli",
        "text": "The floodgates are lit but the pump drums have shifted. Push all three onto gold sockets. Look ahead: you cannot pull a drum. Use Pause, Reset crates or the crank if stuck.",
        "flag": "pump_intro",
        "requires": [
          "locks_done"
        ]
      },
      "r": {
        "title": "Pump reset",
        "text": "Put drums back.",
        "flag": "",
        "requires": [],
        "puzzle": "pump_house",
        "step": 0,
        "reset": true
      },
      "c": {
        "title": "Pump valve",
        "text": "The aligned drums engage. Nia can take travelers safely, even when the tide rises.",
        "flag": "pump_ready",
        "requires": [
          "pump_aligned"
        ],
        "xp": 6
      }
    },
    "doors": {
      "<": {
        "title": "Back to locks",
        "target": "lockworks",
        "spawn": [
          17,
          7
        ],
        "requires": []
      },
      ">": {
        "title": "Lantern tower",
        "target": "lighthouse",
        "spawn": [
          2,
          4
        ],
        "requires": [
          "pump_ready"
        ]
      }
    },
    "push": "pump_house"
  },
  "memory_hall": {
    "name": "Hall of memories",
    "zone": 4,
    "spawn": [
      2,
      1
    ],
    "rows": [
      "TTTTTTTTTTTTTTTTT",
      "T<@a............T",
      "T..TTT..TTT.....T",
      "T...............T",
      "T.....T.........T",
      "T..T..T....T....T",
      "T..T.......T....T",
      "T...............T",
      "T.........T.....T",
      "T....TT...T.....T",
      "T.r...........c.T",
      "TTTTTTTTTTTTTTTTT"
    ],
    "points": {
      "a": {
        "title": "Restorer’s echo",
        "text": "Three archive plinths lie out of place. Restore the carvings to their sockets. Use Pause, Reset crates or the crank if stuck. The village histories are worth more than any one hero.",
        "flag": "memory_intro",
        "requires": [
          "ward"
        ]
      },
      "r": {
        "title": "Reset plinths",
        "text": "Return all plinths to their first positions.",
        "flag": "",
        "requires": [],
        "puzzle": "memory_hall",
        "reset": true,
        "step": 0
      },
      "c": {
        "title": "Restored archive",
        "text": "Do you carry a ward that softens charges, or return this relic’s hearthlight to the village? A stronger ward protects you; hearthlight restores your spirit reserve.",
        "flag": "ward_choice",
        "requires": [
          "memory_restored"
        ],
        "choice": "ward"
      }
    },
    "doors": {
      "<": {
        "title": "Back to echo archive",
        "target": "vault",
        "spawn": [
          17,
          9
        ],
        "requires": []
      }
    },
    "push": "memory_hall"
  }
}

const PUZZLES := {
  "mill": {
    "name": "Windmill",
    "pattern": [
      "West",
      "Brake",
      "Tailrace"
    ],
    "flag": "mill_open",
    "requires": [
      "village_intro"
    ],
    "reward": "The matched channels turn the mill. Flour is ready.",
    "kind": "vector",
    "modulus": 4,
    "labels": [
      "West",
      "Middle",
      "East"
    ],
    "initial": [
      0,
      0,
      0
    ],
    "target": [
      2,
      1,
      3
    ],
    "alternatives": [[0, 0, 1]],
    "effects": [
      [
        1,
        1,
        0
      ],
      [
        0,
        1,
        1
      ],
      [
        0,
        0,
        1
      ]
    ]
  },
  "forest": {
    "name": "Trail stones",
    "pattern": [
      2,
      0,
      1
    ],
    "flag": "forest_pass",
    "requires": [
      "forest_clue",
      "forest_witness"
    ],
    "reward": "The hidden trail opens. You avoided the fox."
  },
  "tide": {
    "name": "Tide gate",
    "pattern": [
      "Wave",
      "Reed",
      "Moon",
      "Heron"
    ],
    "flag": "tide_gate",
    "requires": [
      "marsh_intro"
    ],
    "reward": "The load is balanced; the tide gate opens.",
    "kind": "load",
    "weights": [
      3,
      5,
      9,
      7
    ],
    "target_sum": 12,
    "target_count": 2,
    "include": [
      1
    ],
    "exclude": [
      2
    ]
  },
  "ruin": {
    "name": "Sunrise runes",
    "pattern": [
      "Ash rune",
      "Ember rune",
      "Flame rune"
    ],
    "flag": "ruin_open",
    "requires": [
      "mirror_rubbing",
      "mirror_diagram"
    ],
    "reward": "Sunlight falls into the socket; the inner gate opens.",
    "kind": "vector",
    "modulus": 4,
    "labels": [
      "Ash",
      "Ember",
      "Flame"
    ],
    "values": [
      "N",
      "E",
      "S",
      "W"
    ],
    "initial": [
      0,
      0,
      0
    ],
    "target": [
      1,
      2,
      0
    ],
    "effects": [
      [
        1,
        1,
        0
      ],
      [
        0,
        1,
        1
      ],
      [
        0,
        0,
        1
      ]
    ]
  },
  "axle": {
    "kind": "answer",
    "name": "Axle inventory",
    "pattern": [
      0,
      1,
      2
    ],
    "answer": 1,
    "flag": "axle_found",
    "requires": [
      "axle_clue_a",
      "axle_clue_b"
    ],
    "reward": "A spare round axle pin. Fit it in the workshop next."
  },
  "seed": {
    "kind": "load",
    "name": "Seed reserve",
    "pattern": [
      "Blue bag",
      "Gold jar",
      "Spoiled jar",
      "Damp bag"
    ],
    "weights": [
      1,
      1,
      1,
      1
    ],
    "target_sum": 2,
    "target_count": 2,
    "include": [
      0
    ],
    "exclude": [
      2,
      3
    ],
    "flag": "seed_ready",
    "requires": [
      "seed_clue"
    ],
    "reward": "Two good seed stores are ready. Ask the steward about delivery."
  },
  "fog": {
    "kind": "answer",
    "name": "Fog token",
    "pattern": [
      0,
      1,
      2
    ],
    "answer": 1,
    "flag": "fog_clear",
    "requires": [
      "fog_north",
      "fog_south"
    ],
    "reward": "The bells ring together. A lantern marks the reed road."
  },
  "lock": {
    "kind": "vector",
    "modulus": 2,
    "labels": [
      "A",
      "B",
      "C"
    ],
    "values": [
      "off",
      "on"
    ],
    "initial": [
      1,
      0,
      0
    ],
    "target": [
      1,
      1,
      1
    ],
    "effects": [
      [
        1,
        1,
        0
      ],
      [
        0,
        0,
        1
      ],
      [
        0,
        1,
        1
      ]
    ],
    "name": "Gate lamps",
    "pattern": [
      "A",
      "B",
      "C"
    ],
    "flag": "lock_open",
    "requires": [
      "lock_intro"
    ],
    "reward": "All three lamps glow; the floodgates open."
  },
  "signal": {
    "name": "Ferry beacon",
    "pattern": [
      2,
      3,
      0,
      1
    ],
    "flag": "signal_done",
    "requires": [
      "light_intro",
      "light_clue"
    ],
    "reward": "The four signals guide a ferry through the fog."
  },
  "seal": {
    "kind": "answer",
    "name": "Archive seal",
    "pattern": [
      0,
      1,
      2
    ],
    "answer": 2,
    "flag": "seal_found",
    "requires": [
      "vault_clue_a",
      "vault_clue_b"
    ],
    "reward": "The correct seal opens the guardian niche."
  },
  "ridge_load": {
    "kind": "load",
    "name": "Ridge counterweight",
    "pattern": [
      0,
      1,
      2,
      3
    ],
    "weights": [
      4,
      7,
      6,
      5
    ],
    "target_sum": 11,
    "target_count": 2,
    "include": [
      0
    ],
    "exclude": [],
    "flag": "ridge_balanced",
    "requires": [
      "ridge_intro"
    ],
    "reward": "The counterweights match; the switchback bridge rises."
  },
  "workshop": {
    "kind": "push",
    "name": "Mill workshop",
    "flag": "workshop_done",
    "requires": [
      "workshop_intro"
    ],
    "pattern": [
      0,
      1
    ],
    "width": 15,
    "height": 11,
    "initial": [
      48,
      81
    ],
    "sockets": [
      55,
      77
    ],
    "reward": "Crates rest in their sockets. The mechanism is released."
  },
  "pump_house": {
    "kind": "push",
    "name": "Tidal pump house",
    "flag": "pump_aligned",
    "requires": [
      "pump_intro"
    ],
    "pattern": [
      0,
      1,
      2
    ],
    "width": 17,
    "height": 12,
    "initial": [
      54,
      107,
      145
    ],
    "sockets": [
      61,
      115,
      141
    ],
    "reward": "Crates rest in their sockets. The mechanism is released."
  },
  "memory_hall": {
    "kind": "push",
    "name": "Hall of memories",
    "flag": "memory_restored",
    "requires": [
      "memory_intro"
    ],
    "pattern": [
      0,
      1,
      2
    ],
    "width": 17,
    "height": 12,
    "initial": [
      54,
      94,
      139
    ],
    "sockets": [
      61,
      125,
      149
    ],
    "reward": "Crates rest in their sockets. The mechanism is released."
  }
}

const OBJECTIVES := [
  [
    "ferrin",
    "Speak with Old Ferrin."
  ],
  [
    "lesson",
    "Practice against a Mossling."
  ],
  [
    "trail_clear",
    "Clear the Dusk Bat lesson."
  ],
  [
    "village_intro",
    "Find Mayor Sera in Hearthwick."
  ],
  [
    "gear",
    "Choose a tool at the smith."
  ],
  [
    "axle_found",
    "Find the spare axle in the market granary."
  ],
  [
    "workshop_done",
    "Move the workshop counterweights onto the sockets."
  ],
  [
    "axle_ready",
    "Collect the fitted axle at the workshop bench."
  ],
  [
    "orchard_safe",
    "Clear the boar at the orchard."
  ],
  [
    "mill_open",
    "Balance the windmill’s three channels."
  ],
  [
    "grain",
    "Collect flour from the repaired mill."
  ],
  [
    "seed_ready",
    "Prepare good seed in the mill cellar."
  ],
  [
    "seed_sent",
    "Choose where to send the seed reserve."
  ],
  [
    "village_done",
    "Deliver flour at Mayor’s chest."
  ],
  [
    "forest_intro",
    "Talk to the cartographer."
  ],
  [
    "forest_pass",
    "Open a path through Bramble Wood."
  ],
  [
    "fog_clear",
    "Find the correct token in Fog Grove."
  ],
  [
    "marsh_intro",
    "Speak with the ferryman."
  ],
  [
    "tide_gate",
    "Balance the ferry’s load using Nia’s clue."
  ],
  [
    "reed_clear",
    "Clear the Wisp at the ferry rope."
  ],
  [
    "ferry_ready",
    "Ring the ferry bell."
  ],
  [
    "lock_open",
    "Light the three floodgate lamps."
  ],
  [
    "locks_done",
    "Clear the clam and open the east gate."
  ],
  [
    "pump_aligned",
    "Push tidal pump drums onto their sockets."
  ],
  [
    "pump_ready",
    "Open the aligned pump valve."
  ],
  [
    "signal_done",
    "Reconstruct the lighthouse signals."
  ],
  [
    "ruin_intro",
    "Speak with Archivist Lio."
  ],
  [
    "ruin_open",
    "Use the rubbing and diagram to align the mirrors."
  ],
  [
    "sentinel_clear",
    "Defeat the Ember Sentinel."
  ],
  [
    "ruin_done",
    "Read the Ember Archive."
  ],
  [
    "ward",
    "Retrieve the Ember Ward in the echo archive."
  ],
  [
    "prepared",
    "Speak to Ranger Ada and rest."
  ],
  [
    "ridge_balanced",
    "Match the switchback counterweights."
  ],
  [
    "gale_clear",
    "Clear the switchback sprite."
  ],
  [
    "shade_clear",
    "Face the glass shade."
  ],
  [
    "guardian_clear",
    "Face the cinder guardian."
  ],
  [
    "hall_done",
    "Read the inscription and open the final gate."
  ],
  [
    "won",
    "Face the Cinder Wyrm."
  ],
  [
    "epilogue",
    "Return to Mayor Sera."
  ]
]

const CLASSIC_MAP := [
	"TTTTTTTTTTTTTTTTTTTT",
	"T..,,,..T....~~~..CT",
	"T.H.,,..T.,,.~~~.=.T",
	"T.=..,....,,,.~~.=.T",
	"T.=======.,,,....=.T",
	"T.=..N..=..,,..===.T",
	"T.=.....=======....T",
	"T.@.,,,.....,,,,..TT",
	"T...,,,,..~~.,,,,..T",
	"T..P.,,..~~~~..,,P.T",
	"TTTTTTTTTTTTTTTTTTTT",
]
