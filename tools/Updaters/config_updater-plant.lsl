// config_updater-plant.lsl
// Version 1.02   17 March 2025 
// Checks for old script values in notecard and if present updates notecard

float LIFETIME = 172800.0;
float WATER_TIMES = 2.0;
integer AUTOREPLANT=0;
list BY_PRODUCTS = [];
list BY_PRODUCT_TIMES = [];
integer HAS_WOOD = 0;
float WOOD_TIMES = 2.0;
string WOOD_OBJECT = "SF Wood";
list PLANTS = [];
list PRODUCTS = [];
vector  rezzPosition = <0.0, 1.5, 2.0>;
rotation rezzRot = ZERO_ROTATION;
integer doReset = 1;
integer floatText = TRUE;
integer plantPrims = FALSE;
integer growPrims = FALSE;
integer scaleFactor = 50;
string  SF_WATER_TOWER = "SF Water Tower";
string  SF_WATER="SF Water";
string  SF_MANURE="SF Manure";
string  SF_COMPOSTABLE="SF Compostable";
string  languageCode = "en-GB";
integer keepOldConfig = TRUE;

loadConfig()
{
	string line;
	string cmd;
	string val;
	integer index;
	list tok;
	list lines = llParseString2List(osGetNotecard("config"), ["\n"], []);
	integer count = llGetListLength(lines);

	for (index = 0; index < count; index++)
	{
		line = llList2String(lines, index);

		if (llGetSubString(line, 0, 0) != "#")
		{
			tok = llParseString2List(line, ["="], []);

			if (llList2String(tok,1) != "")
			{
				cmd = llStringTrim(llList2String(tok, 0), STRING_TRIM);
				val = llStringTrim(llList2String(tok, 1), STRING_TRIM);

					 if (cmd == "HAS_WOOD")       HAS_WOOD= (integer)val;
				else if (cmd == "LIFEDAYS")       LIFETIME= 86400.*(float)val;
				else if (cmd == "WATER_TIMES")    WATER_TIMES = (float)val;
				else if (cmd == "AUTOREPLANT")    AUTOREPLANT = (integer)val;
				else if (cmd == "WOOD_TIMES")     WOOD_TIMES  = (float)val;
				else if (cmd == "RESET_ON_REZ")   doReset = (integer)val;
				else if (cmd == "REZ_POSITION")   rezzPosition = (vector)val;
				else if (cmd == "REZ_ROT")        rezzRot = (rotation)val;
				else if (cmd == "FLOAT_TEXT")     floatText = (integer)val;
				else if (cmd == "PLANT_PRIMS")    plantPrims = (integer)val;
				else if (cmd == "GROW_PRIMS")     growPrims = (integer)val;
				else if (cmd == "WOOD_OBJECT")    WOOD_OBJECT = val;
				else if (cmd == "WELL")           SF_WATER_TOWER = val;
				else if (cmd == "WATER_OBJECT")   SF_WATER = val;
				else if (cmd == "MANURE_OBJECT")  SF_MANURE = val;
				else if (cmd == "SF_COMPOSTABLE") SF_COMPOSTABLE = val;
				else if (cmd == "LANG")           languageCode = val;
				else if (cmd == "PLANTLIST")
				{
					PLANTS = llParseString2List(val, [","], []);
				}
				else if (cmd == "PRODUCTLIST")
				{
					PRODUCTS = llParseString2List(val, [","], []);
				}
				else if (cmd == "BY_PRODUCTS")
				{
					BY_PRODUCTS = llParseString2List(val, [","], []);
				}
				else if (cmd == "BY_PRODUCT_TIMES")
				{
					BY_PRODUCT_TIMES = llParseString2List(val, [","], []);
				}
			}
		}
	}
	
	if (llGetInventoryType("config-old") != INVENTORY_NOTECARD)
	{
		string oldCard = osGetNotecard("config");
		llSleep(0.1);
		osMakeNotecard("config-old", oldCard);
		llSleep(0.1);
	}

	if (llGetInventoryType("config") == INVENTORY_NOTECARD)
	{
		llRemoveInventory("config");
		llSleep(0.1);
	}

	list newContents = [];
	newContents += ["# Crop names to show on menu (Short names separated with comma)"];
	newContents += ["PLANTLIST="+llDumpList2String(PLANTS, ",")+"\n"];
	newContents += ["# Full names of products each plant rezzes"];
	newContents += ["PRODUCTLIST="+llDumpList2String(PRODUCTS, ",")+"\n"];
	newContents += ["# Days in growing period. Plant spends LIFEDAYS/3 time in 'New' so total days to be ripe is LIFEDAYS*1.3)"];
	newContents += ["LIFEDAYS="+(string)llRound(LIFETIME/86400)+"\n"];
	newContents += ["# How many times to water the plant during the growing phase"];
	newContents += ["WATER_TIMES="+(string)llRound(WATER_TIMES)+"\n"];
	newContents += ["# Rotation to rez item"];
	newContents += ["REZROT="+(string)rezzRot+"\n"];
	newContents += ["####\n# Rotation to rez item (Rotated 90 degrees on the x-axis compared to this prim)\n#  REZ_ROT=<0.707107, 0.0, 0.0, 0.707107>\n#####\n"];
	newContents += ["# Whether this plant gives a wood product. If yes, the product must be in the contents"];
	newContents += ["HAS_WOOD="+(string)HAS_WOOD+"\n"];
	newContents += ["# How many times to give wood during the growing phase"];
	newContents += ["WOOD_TIMES="+(string)llRound(WOOD_TIMES)+"\n"];
	newContents += ["# Full name of 'wood' product"];
	newContents += ["WOOD_OBJECT="+WOOD_OBJECT+"\n"];
	newContents += ["# Products produced during growing cycle. Can use as well as or instead of 'WOOD' settings"];
	newContents += ["BY_PRODUCTS="+llDumpList2String(BY_PRODUCTS, ",")+"\n"]; 
	newContents += ["# How many times to give by-product during the growing phase"];
	newContents += ["BY_PRODUCT_TIMES="+llDumpList2String(BY_PRODUCT_TIMES, ",")+"\n"];
	newContents += ["# Where to rez harvested items"];
	newContents += ["REZ_POSITION="+(string)rezzPosition+"\n"];
	newContents += ["# Set to 0 to not show the status float text"];
	newContents += ["FLOAT_TEXT="+(string)floatText+"\n"];
	newContents += ["# Full name of place to get water in auto water mode"];
	newContents += ["WELL="+SF_WATER_TOWER+"\n"];
	newContents += ["# Full name of water product to accept for manual watering"];
	newContents += ["WATER_OBJECT="+SF_WATER+"\n"];
	newContents += ["# Full name of product to accept as manure"];
	newContents += ["MANURE_OBJECT="+SF_MANURE+"\n"];
	newContents += ["# Full name of product to give as compostable product"];
	newContents += ["COMPOSTABLE_OBJECT="+SF_COMPOSTABLE+"\n"];
	newContents += ["# Set to 1 to use prims rather than texture for the stages of plant growth"];
	newContents += ["PLANT_PRIMS="+(string)plantPrims+"\n"];
	newContents += ["# If PLANT_PRIMS = 1, set this to 1 to increase the size of the prim as the plant grows"];
	newContents += ["GROW_PRIMS="+(string)growPrims+"\n"];
	newContents += ["# For primplants"];
	newContents += ["SCALE="+(string)scaleFactor+"\n"];
	newContents += ["# Default language"];
	newContents += ["LANG="+languageCode+"\n"];
	newContents += ["# If 1 will do hard reset on rez"];
	newContents += ["RESET_ON_REZ="+(string)doReset+"\n"];

	osMakeNotecard("config",newContents); 

	if (keepOldConfig == FALSE)
	{
		llRemoveInventory("config-old");
		llSleep(0.1);
	}

}

default
{
	state_entry()
	{
		// Alas llGetStartParameter() does not function correctly in some versions of OpenSim so if we get '0' here assume this is one of those!
		keepOldConfig = llGetStartParameter();
		
		if (keepOldConfig == 0)
		{
			keepOldConfig = TRUE;
		}
		else
		{
			// We sent the value incremented by one so we can do above function check
			keepOldConfig = keepOldConfig - 1;
		}
		
		if (llGetInventoryType("FARM-UPDATER") != INVENTORY_SCRIPT)
		{
			
			if (llGetInventoryType("auto-harvest_plugin") == INVENTORY_SCRIPT)
			{
				llRemoveInventory("auto-harvest_plugin");
			}
			
			if (llGetInventoryType("config") == INVENTORY_NOTECARD)
			{
				loadConfig();
				llSleep(2.0);
				llRemoveInventory(llGetScriptName());
			}
		}
		else
		{
			llSetScriptState(llGetScriptName(), FALSE);
		}
	}

	on_rez( integer start_param)
	{
		llResetScript();
	}

}
