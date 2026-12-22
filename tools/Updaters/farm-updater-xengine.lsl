// farm-updater.lsl
/*
This script is used to upgrade SatyrFarm/VivoSim items.
It scans for upgradeable items nearby (96m), asks for it's version and a list of items in its inventory, decides what and if to upgrade and initiates the update.

#Configuration Notecards:
 sfp            = SatyrFarm Password
 settings       = Configuration information
 upgradeables   = List of objects that will be upgraded, one per line
 itemignore     = List of items in own inventory that will not be shared while updating
 uuidignore     = List of ignored UUIDs that won't get updated
 additions      = List of additional items to add ( item1:item2:item3: ...)

 Version 2.01   21 March 2025
*/

integer VERSION;                // VER=600
integer MIN_VERSION = 0;        // MIN-VER=0                [  Only update this version and higher. Set to 0 to update all versions ]
string  VER_DATE;                // DATE=12 March 2025
string TYPE = "-";                // TYPE=Plants (Beta)
integer keepOldConfig = TRUE;    // KEEP-BACKUP=TRUE
integer radius = 20;            // SCAN_RANGE=20
integer timeOut = 180;            // TIMEOUT=180
integer DEBUGMODE;                // DEBUG=FALSE

list UPGRADEABLES = [];
list ITEMIGNORE = [];
list UUIDIGNORE = [];
list ADDITIONS = [];
list myItems;
string PASSWORD;

integer scan;
list clients;
integer counter;
integer counter_none;
integer counter_scan;
string taskStatus;
key requestId;

integer lastTs;


debug(string text)
{
    if (DEBUGMODE == TRUE)
    {
        llOwnerSay("DEBUG:" + llToUpper(llGetScriptName()) + " " + text);
    }
}

setText(string msg, vector colour)
{
    llSetLinkPrimitiveParamsFast(2, [PRIM_TEXT, msg, colour, 1.0]);
}

integer toBool(string value)
{
    integer result = FALSE;

    if (llToUpper(value) == "FALSE")
    {
        result = FALSE;
    }
    else
    {
        result = TRUE;
    }

    return result;
}

messageObj(key objId, string msg, string status)
{
    debug("messageObj: msg=" +msg + "  Current Status="+taskStatus +" New status=" + status);

    if (taskStatus != status)
    {
        taskStatus = status;
    }
    else
    {
        doAbort("Status missmatch");
    }

    llSetTimerEvent(timeOut);
    list check = llGetObjectDetails(objId, [OBJECT_NAME]);

    if (llList2String(check, 0) != "")
    {
        requestId = objId;
        osMessageObject(objId, msg);
    }

}

scanNext()
{
    string target = llList2String(UPGRADEABLES, scan);

    debug("ScanNext: " + target +"\nScan=" + (integer)scan);

    if (target == "")
    {
        string tmpStr = "Update finished.\nScanned for " + (string)counter_scan + " objects.\nUpdated " + (string)counter + " items.\n";

        if (counter_none !=0 )
        {
            tmpStr += "Update not neccessary on " + (string)counter_none + " objects.\n" ;
        }

        llRegionSayTo(llGetOwner(), 0, tmpStr);
        llResetScript();

        return;
    }

    llOwnerSay("Scanning for " + target);
    setText("Scanning for: " + target + "...", <1.0, 0.0, 0.8>);
    ++scan;
    llSensor(target, "", SCRIPTED, radius, PI);
}

loadConfig()
{
    
    if (llGetInventoryType("sfp") == INVENTORY_NONE || llGetInventoryType("settings") == INVENTORY_NONE)
    {
        llOwnerSay("No settings and/or password notecard in inventory! Can't work like that.");
    }
    else
    {
        integer i;
        PASSWORD = llStringTrim(osGetNotecard("sfp"), STRING_TRIM);

        if (llGetInventoryType("settings") != INVENTORY_NONE)
        {
            list lines = llParseString2List(osGetNotecard("settings"), ["\n"], []);
            i;

            for (i=0; i < llGetListLength(lines); i++)
            {
                string line = llStringTrim(llList2String(lines, i), STRING_TRIM);

                if (llGetSubString(line, 0, 0) != "#")
                {
                    list tok = llParseStringKeepNulls(line, ["="], []);
                    string cmd = llList2String(tok, 0);
                    string val = llList2String(tok, 1);
                    if      (cmd == "VER")            VERSION = (integer)val;
                    else if (cmd == "MIN-VER")        MIN_VERSION = (integer)val;
                    else if (cmd == "DATE")            VER_DATE = val;
                    else if (cmd == "TYPE")            TYPE  = val;
                    else if (cmd == "KEEP-BACKUP")    keepOldConfig = toBool(val);
                    else if (cmd == "SCAN_RANGE")    radius = (integer)val;
                    else if (cmd =="TIMEOUT")         timeOut = (integer)val;
                    else if (cmd == "DEBUG")        DEBUGMODE = toBool(val); 
                }
            }
        }

        if (llGetInventoryType("upgradeables") != INVENTORY_NONE)
        {
            UPGRADEABLES = llParseString2List(osGetNotecard("upgradeables"), ["\n"], []);
        }

        if (llGetInventoryType("itemignore") != INVENTORY_NONE)
        {
            ITEMIGNORE = llParseString2List(osGetNotecard("itemignore"), ["\n"], []);
        }

        if (llGetInventoryType("uuidignore") != INVENTORY_NONE)
        {
            UUIDIGNORE = llParseString2List(osGetNotecard("uuidignore"), ["\n"], []);
        }

        if (llGetInventoryType("additions") != INVENTORY_NONE)
        {
            ADDITIONS = [];
            list addnc = llParseString2List(osGetNotecard("additions"), ["\n"], []);
            integer c = llGetListLength(addnc);

            while (c--)
            {
                ADDITIONS += llParseStringKeepNulls(llList2String(addnc, c), [":"], []);
            }
        }
        
        myItems = [];
        integer len = llGetInventoryNumber(INVENTORY_ALL);

        while (len--)
        {
            myItems += [llGetInventoryName(INVENTORY_ALL, len)];
        }
    }
}

string itemsToReplace(string sItems, key kObject)
{
    list lReplace = [];
    integer found_add = llListFindList(ADDITIONS, [llKey2Name(kObject)]) + 1;

    if (found_add)
    {
        lReplace += llParseString2List(llList2String(ADDITIONS, found_add), [","], []);
    }

    list lItems = llParseString2List(sItems, [","], []);
    integer i = llGetListLength(lItems);
    integer c;

    for (c = 0; c < i;  c++)
    {
        string item = llList2String(lItems, c);

        if (llListFindList(myItems, [item]) != -1 && llListFindList(ITEMIGNORE, [item]) == -1 && llListFindList(lReplace, [item]) == -1)
        {
            lReplace += [item];
        }
    }

    debug("itemsToReplace:n" + llDumpList2String(lReplace, ","));

    return llDumpList2String(lReplace, ",");
}

string FormatDecimal(float number, integer precision)
{
    float roundingValue = llPow(10, -precision)*0.5;
    float rounded;

    if (number < 0)
    {
        rounded = number - roundingValue;
    }
    else
    {
        rounded = number + roundingValue;
    }

    if (precision < 1) 
    {
        integer intRounding = (integer)llPow(10, -precision);
        rounded = (integer)rounded/intRounding*intRounding;
        precision = -1; 
    }

    string strNumber = (string)rounded;
    return llGetSubString(strNumber, 0, llSubStringIndex(strNumber, ".") + precision);
}

doAbort(string msg)
{
    llOwnerSay("ERROR, HALTING SCRIPT: " +msg);

    state paused;
}

default
{
    state_entry()
    {
        debug("state_entry: default");

        if (osGetScriptEngineName() == "YEngine")
        {
            doAbort("Sorry, this script only works on XEngine regions.");
        }
        else
        {
            llSetColor(<1.0, 1.0, 1.0>, 4);
            llSetColor(<0.0, 0.0, 0.0>, 0);
            llSetTextureAnim(FALSE, ALL_SIDES, 0, 0, 0.0, 0.0, 1.0);
            loadConfig();
            string verText;
            string endText = "";
            taskStatus = "";

            if (VERSION != -1)
            {
                verText = FormatDecimal((float)VERSION/100, 2);
            }
            else
            {
                verText = "ALL";
            }

            string minVerText;

            if (MIN_VERSION != 0)
            {
                minVerText = " (Min:"+FormatDecimal((float)MIN_VERSION/100, 2)+")";
            }
            
            if (DEBUGMODE == TRUE)
            {
                endText = ("\n--Debug on--");
            }

            setText("UPDATE SCRIPT TYPE: " +TYPE +"\n \nUpdate to version: " +verText +minVerText +"\n" +VER_DATE +endText +"\n" , <0.8,1.0,0.8>);
        }
    }

    touch_start(integer n)
    {
        if (llDetectedKey(0) != llGetOwner())
        {
            llSay(0, "Sorry, you are not my owner");
            return;
        }

        state update;
    }

    changed(integer change)
    {
        if (change & CHANGED_INVENTORY)
        {
            llResetScript();
        }
    }

    on_rez(integer start_param)
    {
        llResetScript();
    }

}


state update
{
    state_entry()
    {
        debug("state_entry: update");

        setText("Update Running...\nTouch to cancel", <0.0,1.0,0.2>);
        llSetColor(<0.0, 1.0, 0.75>, 4);
        llSetColor(<1.0, 1.0, 1.0>, 0);
        llSetTextureAnim(ANIM_ON | LOOP, 0, 8, 6, 0.0, 48.0, 10.0);
        counter = 0;
        counter_none = 0;
        counter_scan = 0;
        scan = 0;
        scanNext();
    }

    sensor(integer n)
    {
        debug("Sensor: " +(string)n);

        clients = [];
        key owner = llGetOwner();

        while (n--)
        {
            key det = llDetectedKey(n);

            if (owner == llGetOwnerKey(det) && llListFindList(UUIDIGNORE, [(string)det]) == -1)
            {
                clients += [det];
            }
        }

        llSetTimerEvent(2.0);
    }

    timer()
    {
        debug("Timer: Clients=" +llDumpList2String(clients, ":") + "\nTASKSTATUS:" + taskStatus);

        llSetTimerEvent(0.0);

        if (clients == [])
        {
            scanNext();
            return;
        }

        if (taskStatus == "")
        {
            key target = llList2Key(clients, 0);
            clients = llDeleteSubList(clients, 0, 0);
            llOwnerSay(" \n-------------\nChecking " + llKey2Name(target) + "\n" + (string)target + " (from: " + (string)llGetKey());
            ++counter_scan;

            llSetTimerEvent(10.0);

            //lastTs = llGetUnixTime();
            messageObj(target, "VERSION-CHECK|" + PASSWORD + "|" + (string)llGetKey(), "REQUEST_VERSION-CHECK");
        }
        else
        {
            doAbort("Status mismatch");
        }
    }

    no_sensor()
    {
        llOwnerSay("No item found");
        scanNext();
    }

    dataserver(key k, string m)
    {
        debug("dataserver: QueryID:" +(string)k +" data string=" + m +"\ntaskStatus:" + taskStatus);

        if (k == requestId)
        {
            list cmd = llParseString2List(m, ["|"], []);

            if (llList2String(cmd,1) != PASSWORD)
            {
                llOwnerSay("Password not found in data stream!");
                return;
            }

            string command = llList2String(cmd, 0);

            if (command == "VERSION-REPLY")
            {
                taskStatus = "";
                integer iVersion = llList2Integer(cmd,3);
                
                debug("iVersion: " + (string)iVersion);

                if ((iVersion != VERSION) || (VERSION == -1))
                {
                    if (iVersion >= MIN_VERSION)
                    {
                        string repstr = itemsToReplace(llList2String(cmd,4), llList2Key(cmd, 2));

                        if (repstr != "")
                        {
                            llOwnerSay("Update possible - trying to update item...");
                            messageObj(llList2Key(cmd, 2), "DO-UPDATE|"+PASSWORD+"|"+(string)llGetKey()+"|"+repstr, "REQUEST_DO-UPDATE");
                            llSetTimerEvent(20.0);

                            return;
                        }
                    }
                }

                ++counter_none;
                llSetTimerEvent(0.5);
            }
            else if (command == "DO-UPDATE-REPLY")
            {
                taskStatus = "";
                //llSleep(2.0);
                key kobject = llList2Key(cmd, 2);
                integer ipin = llList2Integer(cmd, 3);
                list litems = llParseString2List(llList2String(cmd, 4), [","], []);
                integer type;
                string sitem;
                integer d = llGetListLength(litems);
                integer c;

                for (c = 0; c < d; c++)
                {
                    sitem = llList2String(litems, c);

                    if (llListFindList(ITEMIGNORE, [sitem]) == -1)
                    {
                        type = llGetInventoryType(sitem);

                        if (type == INVENTORY_SCRIPT)
                        {
                            // Send script to object including adding 1 to keepOldConfig so recieving script know that if it processes as '0' that grid does not support correct function of llGetStartParameter
                            llRemoteLoadScriptPin(kobject, sitem, ipin, TRUE, keepOldConfig + 1);
                        }
                        else if (type != INVENTORY_NONE)
                        {
                            llGiveInventory(kobject, sitem);
                        }
                    }
                }

                d = llGetListLength(ADDITIONS);

                if (d >0)
                {
                    for (c = 0; c < d; c++)
                    {
                        sitem = llList2String(ADDITIONS, c);
                        type = llGetInventoryType(sitem);

                        if (type == INVENTORY_SCRIPT)
                        {
                            llRemoteLoadScriptPin(kobject, sitem, ipin, TRUE, 0);
                        }
                        else if (type != INVENTORY_NONE)
                        {
                            llGiveInventory(kobject, sitem);
                        }
                    }
                }

                llOwnerSay("Updated items: \n    " + llList2String(cmd,4) + "\n-----------");
                ++counter;
                llSetTimerEvent(1.0);
            }
        }
        else
        {
            llOwnerSay("key missmatch: Got " +(string)k +"  Expecting " +(string)requestId);
        }
    }

    touch_start(integer n)
    {
        debug("Touched in state_update...");

        llOwnerSay("Update cancelled");
        llResetScript();
    }

    on_rez(integer start_param)
    {
        state default;
    }

}


state paused
{
    state_entry()
    {
        llOwnerSay("ENTERING PAUSED STATE");
        llSetColor(<1.0, 0.0, 0.0>, 4);
        llSetColor(<0.0, 0.0, 0.0>, 0);
        llSetTextureAnim(FALSE, ALL_SIDES, 0, 0, 0.0, 0.0, 1.0);
        setText("Paused due to error", <1.0,0.0,0.2>);
    }

    on_rez(integer start_param)
    {
        llResetScript();
    }

}

