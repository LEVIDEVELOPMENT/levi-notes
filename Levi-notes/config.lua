-- Levi-notes © 2027 LEVI. All rights reserved. Free to use, not to sell or upload again. See LICENSE.txt | https://discord.gg/MmFq9zenuY
Config = {}

Config.Command = 'note'      -- write a note
Config.Pocket = 'notes'      -- the notes you took
Config.Key = ''              -- a key for writing, like 'F7'. Empty: only the command. Players can change it in the game settings
Config.Clear = 'noteclear'   -- admins: removes the notes around you. /noteclear 20 = 20 meters. Needs: add_ace group.admin command.noteclear allow

Config.Accent = '#D8371F'    -- the colour of the main button
Config.Size = 0.24           -- how wide the paper is in the world, in meters
Config.See = 25.0            -- from how far you see a note
Config.Read = 2.2            -- how close you stand to read it
Config.Reach = 2.5           -- how far your hand goes when you stick it

Config.Days = 3              -- after so many days a note is gone. 0 = it stays until somebody takes it
Config.Max = 5               -- notes of one player on the street at the same time
Config.Total = 300           -- notes of all players on the street at the same time
Config.PocketMax = 20        -- notes one player can carry
Config.Wait = 5              -- seconds between two notes
Config.Log = true            -- writes in the server console who wrote what

-- every word the player sees
Config.Text = {
    stick = 'Stick it', clear = 'Clear', close = 'Close',
    take = 'Take it', reply = 'Write back', tear = 'Tear it up',
    read = 'Read the note', turn = 'Turn', back = 'Back', look = 'Look at a wall, a door or a car',
    write = 'Write here', big = 'Big last line', of = '%d of %d',

    taken = 'The note is in your pocket. Open it with /%s',
    torn = 'The note is gone',
    empty = 'You have no notes in your pocket',
    gone = 'Somebody took this note already',
    far = 'You are too far away',
    full = 'Your pocket is full. Tear up a note first',
    max = 'You have too many notes on the street. Take one down first',
    total = 'There are too many notes in the city right now',
    wait = 'Wait a few seconds before the next note',
    car = 'Get out of the car first',
    place = 'A note does not stick here',
    fail = 'That did not work. Try again',
    cleared = '%d notes removed',
    help = 'Write a note and stick it on a car, a wall or a door',
    helpPocket = 'Read the notes you took',
}
