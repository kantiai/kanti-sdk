//=============================================================================
// RPG Maker MZ - Kanti Tiny: every message spoken, offline
//=============================================================================
/*:
 * @target MZ
 * @plugindesc Your characters talk. Every message is spoken, offline. English.
 * @author Kanti AI
 * @url https://kantiai.com/?utm_source=rpgmaker
 *
 * @param messages
 * @text Speak every message
 * @type boolean
 * @default true
 * @desc Speaks each Show Text message. Turn it off to use only the Speak command.
 *
 * @param speakers
 * @text Only these speakers
 * @type string[]
 * @default []
 * @desc Names as in the Name box of Show Text. Empty: everybody speaks.
 *
 * @param volume
 * @text Volume
 * @type number
 * @max 100
 * @default 90
 * @desc From 0 to 100. The player's SE Volume counts too.
 *
 * @param mouth
 * @text Mouth variable
 * @type variable
 * @default 0
 * @desc This variable follows the voice from 0 (shut) to 100 (wide open).
 *
 * @command speak
 * @text Speak
 * @desc Says a line without a message window.
 * @arg text
 * @type multiline_string
 * @text Dialogue
 * @arg reading
 * @type number
 * @default 0
 * @text Reading
 * @desc 0 is the usual reading. Each number from 1 up says the line a little differently.
 *
 * @command stop
 * @text Stop speaking
 *
 * @help
 * 1. Turn the plugin on. That is all: every Show Text message is now spoken.
 * 2. For a mouth, choose a Mouth variable and use it in a picture or an event page.
 *
 * The voice is made on the player's device. There is nothing to record, no API
 * key and no server. Text codes such as \C[2] and \V[1] work: codes for colours
 * and icons are left out, names and numbers are spoken.
 *
 * In a browser the sound starts after the first click, touch or key.
 *
 * Free for commercial games, Apache License 2.0. Put LICENSE, NOTICE and
 * CMUDICT-LICENSE from the download next to your game.
 */
