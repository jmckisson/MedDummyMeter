gmcp.Event = gmcp.Event or {}
gmcp.Event.Combat = gmcp.Event.Combat or {}

echo("\nStarting Combat...\n")
gmcp.Event.Combat.Start = { source ="Humera" }
raiseEvent("gmcp.Event.Combat.Start")

timeframe(
    function(value)
        if value then
            if value.source then
                gmcp.Event.Combat.Damage = value
                --echo("\nPerforming Combat Event:\n")
                --display(value)
                raiseEvent("gmcp.Event.Combat.Damage")
            else
                raiseEvent("gmcp.Event.Combat.Round")
            end
        else
            gmcp.Event.Combat.End = { source="Humera" }
            echo("\nStopping Combat...\n")
            raiseEvent("gmcp.Event.Combat.End")
        end
    end, 
    -- true_time
    {0, {source="Humera", srcClass="Mage", srcLvl=31, target="Dummy", skill="Shockwave", amount=150, type="magic" }},
    5,      -- nil_time

    -- Round 1
    {0.25, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=30,type="melee"}},
    {0.30, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=85,type="melee"}},
    {0.35, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=120,type="spell"}},
    {0.37, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=25,type="melee"}},
    {0.40, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=200,type="melee"}},
    {0.45, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Lightning Bolt",amount=140,type="magic"}},
    {0.50, {}}, -- end round 1

    -- Round 2
    {0.55, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=28,type="melee"}},
    {0.57, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Fireball",amount=180,type="magic"}},
    {0.60, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=95,type="melee"}},
    {0.63, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=22,type="melee"}},
    {0.66, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=45,type="melee"}},
    {0.70, {}}, -- end round 2

    -- Round 3
    {0.75, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=32,type="melee"}},
    {0.78, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Bash",amount=70,type="melee"}},
    {0.79, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Kick",amount=40,type="melee"}},
    {0.82, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Smite",amount=110,type="spell"}},
    {0.83, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=20,type="melee"}},
    {0.86, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=190,type="melee"}},
    {0.90, {}}, -- end round 3

    -- Round 4
    {0.95, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=26,type="melee"}},
    {0.96, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Shockwave",amount=160,type="magic"}},
    {0.97, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Frost Shards",amount=130,type="magic"}},
    {1.00, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=90,type="melee"}},
    {1.03, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=24,type="melee"}},
    {1.06, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=35,type="melee"}},
    {1.10, {}}, -- end round 4

    -- Round 5
    {1.15, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=30,type="melee"}},
    {1.18, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=100,type="melee"}},
    {1.21, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=125,type="spell"}},
    {1.22, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Holy Strike",amount=90,type="spell"}},
    {1.23, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=18,type="melee"}},
    {1.26, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Twist",amount=55,type="melee"}},
    {1.30, {}}, -- end round 5

    -- Round 6
    {1.35, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=25,type="melee"}},
    {1.36, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Lightning Bolt",amount=155,type="magic"}},
    {1.40, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=80,type="melee"}},
    {1.41, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Kick",amount=35,type="melee"}},
    {1.44, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=21,type="melee"}},
    {1.47, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=210,type="melee"}},
    {1.50, {}}, -- end round 6

    -- Round 7
    {1.55, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=29,type="melee"}},
    {1.58, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Bash",amount=75,type="melee"}},
    {1.61, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Smite",amount=115,type="spell"}},
    {1.62, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=23,type="melee"}},
    {1.65, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=40,type="melee"}},
    {1.66, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Twist",amount=50,type="melee"}},
    {1.70, {}}, -- end round 7

    -- Round 8
    {1.75, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=27,type="melee"}},
    {1.76, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Fireball",amount=175,type="magic"}},
    {1.80, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=105,type="melee"}},
    {1.83, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=130,type="spell"}},
    {1.84, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=19,type="melee"}},
    {1.87, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=195,type="melee"}},
    {1.90, {}}, -- end round 8

    -- Round 9
    {1.95, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=31,type="melee"}},
    {1.96, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Shockwave",amount=145,type="magic"}},
    {2.00, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=88,type="melee"}},
    {2.01, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Bash",amount=65,type="melee"}},
    {2.04, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=22,type="melee"}},
    {2.07, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=42,type="melee"}},
    {2.10, {}}, -- end round 9

    -- Round 10
    {2.15, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=28,type="melee"}},
    {2.16, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Frost Shards",amount=135,type="magic"}},
    {2.17, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Lightning Bolt",amount=148,type="magic"}},
    {2.20, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=98,type="melee"}},
    {2.23, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Holy Strike",amount=95,type="spell"}},
    {2.24, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=20,type="melee"}},
    {2.27, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=205,type="melee"}},
    {2.30, {}}, -- end round 10

    -- Round 11
    {2.35, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=26,type="melee"}},
    {2.38, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=82,type="melee"}},
    {2.41, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=118,type="spell"}},
    {2.42, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Smite",amount=105,type="spell"}},
    {2.43, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=24,type="melee"}},
    {2.46, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Twist",amount=48,type="melee"}},
    {2.50, {}}, -- end round 11

    -- Round 12
    {2.55, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=33,type="melee"}},
    {2.56, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Fireball",amount=185,type="magic"}},
    {2.60, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Bash",amount=72,type="melee"}},
    {2.61, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Kick",amount=38,type="melee"}},
    {2.64, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=21,type="melee"}},
    {2.67, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=215,type="melee"}},
    {2.70, {}}, -- end round 12

    -- Round 13
    {2.75, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=30,type="melee"}},
    {2.76, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Shockwave",amount=155,type="magic"}},
    {2.80, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=92,type="melee"}},
    {2.83, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=122,type="spell"}},
    {2.84, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=23,type="melee"}},
    {2.87, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=38,type="melee"}},
    {2.88, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Twist",amount=52,type="melee"}},
    {2.90, {}}, -- end round 13

    -- Round 14
    {2.95, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=27,type="melee"}},
    {2.96, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Lightning Bolt",amount=150,type="magic"}},
    {2.97, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Frost Shards",amount=125,type="magic"}},
    {3.00, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=87,type="melee"}},
    {3.03, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=20,type="melee"}},
    {3.06, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=198,type="melee"}},
    {3.10, {}}, -- end round 14

    -- Round 15
    {3.15, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=29,type="melee"}},
    {3.18, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Bash",amount=78,type="melee"}},
    {3.19, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=96,type="melee"}},
    {3.22, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Smite",amount=112,type="spell"}},
    {3.23, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Holy Strike",amount=88,type="spell"}},
    {3.24, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=19,type="melee"}},
    {3.27, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=44,type="melee"}},
    {3.30, {}}, -- end round 15

    -- Round 16
    {3.35, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=31,type="melee"}},
    {3.36, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Fireball",amount=190,type="magic"}},
    {3.40, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=84,type="melee"}},
    {3.43, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=128,type="spell"}},
    {3.44, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=22,type="melee"}},
    {3.47, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=208,type="melee"}},
    {3.48, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Twist",amount=46,type="melee"}},
    {3.50, {}}, -- end round 16

    -- Round 17
    {3.55, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=25,type="melee"}},
    {3.56, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Shockwave",amount=165,type="magic"}},
    {3.60, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=102,type="melee"}},
    {3.61, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Kick",amount=42,type="melee"}},
    {3.64, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=25,type="melee"}},
    {3.67, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=36,type="melee"}},
    {3.70, {}}, -- end round 17

    -- Round 18
    {3.75, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=28,type="melee"}},
    {3.76, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Lightning Bolt",amount=142,type="magic"}},
    {3.77, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Fireball",amount=170,type="magic"}},
    {3.80, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=91,type="melee"}},
    {3.83, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=135,type="spell"}},
    {3.84, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Smite",amount=108,type="spell"}},
    {3.85, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=21,type="melee"}},
    {3.88, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=220,type="melee"}},
    {3.90, {}}, -- end round 18

    -- Round 19
    {3.95, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=33,type="melee"}},
    {3.98, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Bash",amount=68,type="melee"}},
    {3.99, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Slash",amount=86,type="melee"}},
    {4.02, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Holy Strike",amount=92,type="spell"}},
    {4.03, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=23,type="melee"}},
    {4.06, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Twist",amount=58,type="melee"}},
    {4.07, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Pierce",amount=41,type="melee"}},
    {4.10, {}}, -- end round 19

    -- Round 20
    {4.15, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Melee",amount=30,type="melee"}},
    {4.16, {source="Humera",srcClass="Mage",srcLvl=31,target="Dummy",skill="Frost Shards",amount=140,type="magic"}},
    {4.20, {source="Graxor",srcClass="Warrior",srcLvl=28,target="Dummy",skill="Cleave",amount=110,type="melee"}},
    {4.23, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Harm",amount=132,type="spell"}},
    {4.24, {source="Lyelle",srcClass="Cleric",srcLvl=30,target="Dummy",skill="Melee",amount=20,type="melee"}},
    {4.27, {source="Shadowvex",srcClass="Thief",srcLvl=29,target="Dummy",skill="Backstab",amount=225,type="melee"}}
)



