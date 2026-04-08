return {
    id = "level_01",
    title = "The Glass Orbit",
    startNode = 1,
    nodes = {
        [1] = {
            text = "I opened my eyes, but the world was missing. There was only the sharp scent of ozone and the rhythmic sound of a heartbeat.",
            shape = "line",
            direction = "right",
            spacing = 15,
            nextNode = 2
        },
        [2] = {
            text = " The void beneath my feet felt like polished obsidian. I took a step forward, and then another, my path bending into a slow, wide arc.",
            shape = "arc",
            radius = 300,
            arcDirection = "up_right",
            nextNode = 3
        },
        [3] = {
            text = " In the center of the arc floated a doorframe made entirely of frozen breath. ",
            shape = "line",
            direction = "inward_to_center",
            nextNode = "crossroad_1"
        },
        ["crossroad_1"] = {
            type = "branch",
            branches = {
                ["A"] = {
                    text = "[ I reached out and shattered the frozen breath. ]",
                    shape = "line",
                    angle = 45,
                    nextNode = 4
                },
                ["B"] = {
                    text = "[ I stepped carefully through the empty frame. ]",
                    shape = "line",
                    angle = 0,
                    nextNode = 5
                }
            }
        },
        [4] = {
            text = " The cold bit into my skin. The void inhaled sharply, and gravity decided to reverse itself. I was falling upwards into a sea of white noise.",
            shape = "line",
            angle = -90,
            effect = "vibrate",
            isEnd = true
        },
        [5] = {
            text = " The heartbeat stopped. A single, giant moth with wings made of static landed on my shoulder. It whispered my name.",
            shape = "sine_wave",
            amplitude = 40,
            frequency = 0.1,
            isEnd = true
        }
    }
}
