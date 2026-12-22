// andam.lsl
// This script is used to add damge functions to animals

float VERSION = 6.00;  // BETA 20 December 2026
integer DEBUGMODE = TRUE;

debug(string text)
{
	if (DEBUGMODE == TRUE) llOwnerSay("DEBUG_" + llToUpper(llGetScriptName()) + " " + text);
}

// config notecard can override these
integer  DO_DAMAGE            = FALSE;    // DO_DAMAGE=0          Set to 1 if animal can do damage to things
list     damageObjectsList    = [];       // DAMAGE_OBJECTS=      A comma separated list of plants an animal can damage (e.g.  Corn,Wheat,Barley)
integer  searchRadius        = 0;         // SEARCH_RADIUS=10     Will search for items to damage within this radius from the animal
integer  attackAvatar       = FALSE;      // ATTACK_AVATAR=0      Set to 1 for the animal to attack avatars, 0 not to
integer  attackRadius        = 0;         // ATTACK_RADIUS=2      How close an avater needs to be before being attacked
string   attackType         = "STING";    // ATTACK_TYPE=Sting    Can be Sting, Bite, Maulor Burn
string   animalName            = "";      // NAME=Fire ant
string   languageCode        = "en-GB";   // LANG=en-GB

// Language support
string TXT_ALERT = "Watch out";
string TXT_LANGUAGE="@";
string SUFFIX = "A1";

// Other variables
string  PASSWORD="*";
integer FARM_CHANNEL = -911201;
string  status = "";
integer searchInterval = 60;
key     damageTarget = NULL_KEY;
key     lastUser = NULL_KEY;
integer lastTs;
integer angryLevel;
string  sensorMode = "avatars";   // Can be 'avatars', 'crops' or 'off'

integer chan(key u)
{
	return -1 - (integer)("0x" + llGetSubString( (string) u, -6, -1) )-393;
}

loadAnConfig()
{
	//sfp notecard
	PASSWORD = osGetNotecardLine("sfp", 0);

	//config notecard
	if (llGetInventoryType("an_config") == INVENTORY_NOTECARD)
	{
		list lines = llParseString2List(osGetNotecard("an_config"), ["\n"], []);
		string line;
		integer i;

		for (i=0; i < llGetListLength(lines); i++)
		{
			line = llList2String(lines, i);

			if (llGetSubString(line, 0, 0) != "#")
			{
				list tok = llParseString2List(line, ["="], []);

				if (llList2String(tok,1) != "")
				{
					string cmd=llStringTrim(llList2String(tok, 0), STRING_TRIM);
					string val=llStringTrim(llList2String(tok, 1), STRING_TRIM);
						 if (cmd == "DO_DAMAGE")        DO_DAMAGE = (integer)val;
					else if (cmd == "DAMAGE_OBJECTS")
					{
						damageObjectsList = llParseString2List(val, [","] , []);
					}
					else if (cmd == "SEARCH_RADIUS")   searchRadius = (integer)val;
					else if (cmd == "ATTACK_AVATAR")   attackAvatar = (integer)val;
					else if (cmd == "ATTACK_RADIUS")   attackRadius = (integer)val;
					else if (cmd == "ATTACK_TYPE")     attackType = llToUpper(val);
					else if (cmd == "NAME")            animalName = val;
					else if (cmd == "LANG")            languageCode = val;
				}
			}
		}
	}
}

loadLanguage(string langCode)
{
	// optional language notecard
	string languageNC = langCode + "-lang" + SUFFIX;

	if (llGetInventoryType(languageNC) == INVENTORY_NOTECARD)
	{
		string  cmd;
		string  val;
		string  line;
		list    tok;
		list    lines = llParseStringKeepNulls(osGetNotecard(languageNC), ["\n"], []);
		integer i;

		for (i=0; i < llGetListLength(lines); i++)
		{
			line = llList2String(lines, i);

			if (llGetSubString(line, 0, 0) != "#")
			{
				tok = llParseString2List(line, ["="], []);

				if (llList2String(tok,1) != "")
				{
					cmd=llStringTrim(llList2String(tok, 0), STRING_TRIM);
					val=llStringTrim(llList2String(tok, 1), STRING_TRIM);

					// Remove start and end " marks
					val = llGetSubString(val, 1, -2);

					// Now check for language translations
						 if (cmd == "TXT_ALERT") TXT_ALERT = val;
					else if (cmd == "TXT_LANGUAGE") TXT_LANGUAGE = val;
				}
			}
		}
	}
}

messageObj(key objId, string msg)
{
	list check = llGetObjectDetails(objId, [OBJECT_NAME]);

	if (llList2String(check, 0) != "")
	{
		osMessageObject(objId, msg);
	}
}

increaseAnger()
{
	angryLevel +=15;

	if (angryLevel > 100)
	{
		angryLevel = 100;
	}
}



default
{
	on_rez(integer n)
	{
		llResetScript();
	}

	state_entry()
	{
		lastTs = llGetUnixTime();
		angryLevel = 0;
		// Load config and language strings
		loadAnConfig();
		loadLanguage(languageCode);
		// Set to true or false based on if we have ATTACK_AVATAR true or false
		llVolumeDetect(attackAvatar);

		if (DO_DAMAGE == TRUE)
		{
			if (attackAvatar == FALSE)
			{
				// We can scan just for scripted objects
				if ((searchRadius == 0) || (searchRadius > 96))
				{
					// Put sensible default as bad searchRadius given
					searchRadius = 45;
				}

				if (llGetListLength(damageObjectsList) > 0)
				{
					sensorMode = "off";
					llSensorRepeat("", "", SCRIPTED, searchRadius, PI, 60);
				}
				else
				{
					// No objects to attack given
					llOwnerSay("DO_DAMAGE set but nothing to damage has been specified.");
				}
			}
			else
			{
				if (llGetListLength(damageObjectsList) == 0)
				{
					// If here this means only avatars are attacked
					sensorMode = "off";
					llSensorRepeat("", "", AGENT, attackRadius, PI, 20);
				}
				else
				{
					// We need to detect both Avatars and scripted objects
					sensorMode = "crops";
					llSensor("", "", SCRIPTED, searchRadius, PI);
				}
			}

		}
	}

	collision_start(integer n)
	{
		if (attackAvatar == TRUE)
		{
			lastUser = llDetectedKey(0);
			llRegionSayTo(lastUser, 0, TXT_ALERT + " " +animalName +"!");
			increaseAnger();

			llRegionSay(FARM_CHANNEL, attackType + "|" + PASSWORD + "|" + (string)lastUser + "|" + animalName + "|" + (integer)(angryLevel * 0.5));
			llMessageLinked(LINK_SET, angryLevel, "ANGER_LEVEL", NULL_KEY);
			llSetTimerEvent(15);
		}
	}

	sensor(integer count)
	{
		debug("SENSOR:" +sensorMode +"  Count=" + (string)count +"  attackAvatar=" + (string)attackAvatar);
		integer i = 0;

		if (sensorMode == "avatars")
		{
			debug("sensor found agents=" +(string)count);
			// We found an avatar so see if one we attack
			while (i < count)
			{
				damageTarget = llDetectedKey(i);
				// message their HUD
				increaseAnger();
				llRegionSay(FARM_CHANNEL, attackType + "|" + PASSWORD + "|" + (string)damageTarget + "|" + animalName + "|" + (integer)(angryLevel * 0.5));
				llMessageLinked(LINK_SET, angryLevel, "ANGER_LEVEL", NULL_KEY);
				i +=1;
			}

			sensorMode = "crops";
			llSetTimerEvent(60.0);
		}
		else
		{
			debug("sensor found scripted objects=" +(string)count);
			// Check scripted objects to so if one we damage
			integer index;
			list descriptionData;
			i = 0;

			while (i < count)
			{
				descriptionData = llParseString2List(llList2String(llGetObjectDetails(llDetectedKey(i), [OBJECT_DESC]),0), [";"], []);
				index = llListFindList(damageObjectsList, [llList2String(descriptionData, 1)]);

				if (index != -1)
				{
					// Found a valid crop so damage it
					debug("Sending damage to: " + (string)llDetectedKey(i));
					messageObj(llDetectedKey(i), "DAMAGE" + "|" + PASSWORD + "|" + animalName);
				}
				
				i +=1;
			}

			sensorMode = "avatars";
			llSetTimerEvent(20.0);
		}
	}

	no_sensor()
	{    
		llSensorRemove();
		llSetTimerEvent(0.0);

		if (sensorMode == "crops")
		{
			sensorMode = "avatars";
			llSensor("", "", AGENT, attackRadius, PI);
		}
		else
		{
			sensorMode = "crops";
			llSensor("", "", SCRIPTED, searchRadius, PI);
		}
	}

	changed(integer change)
	{
		if (change & CHANGED_INVENTORY)
		{
			llResetScript();
		}
	}

	link_message(integer sender, integer val, string m, key id)
	{
		debug("link_message="+m);
		list tok = llParseString2List(m, ["|"], []);
		string cmd = llList2String(tok,0);

		if (cmd == "SET-LANG")
		{
			languageCode = llList2String(tok, 1);
			loadLanguage(languageCode);
		}
	}

	timer()
	{
		debug("timer: sensorMode=" + sensorMode);
		angryLevel = angryLevel - 5;

		if (angryLevel < 0)
		{
			angryLevel = 0;
			llSetTimerEvent(0);
		}

		llMessageLinked(LINK_SET, angryLevel, "ANGER_LEVEL", NULL_KEY);

		if (sensorMode != "OFF")
		{
			if (sensorMode == "crops")
			{
				llSensor("", "", SCRIPTED, searchRadius, PI);
				debug("timed sensor for crops");
			}
			else
			{
				llSensor("", "", AGENT, attackRadius, PI);
				debug("timed sensor for agents");
			}
		}
	}

}
