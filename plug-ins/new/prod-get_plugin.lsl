// prod-get_plugin.lsl
// Used to add a product to this items inventory if available in a region store
//
float VERSION = 6.10;    // 17 December 2026

integer DEBUGMODE = FALSE;

integer FARM_CHANNEL = -911201;
string  PASSWORD="*";
key     ownKey;
string  status;
string  lookingFor;
integer listener=-1;
list    sources = [];

debug(string text)
{
    if (DEBUGMODE == TRUE) llOwnerSay("DEBUG:" + llToUpper(llGetScriptName()) + " " + text);
}


// --- STATE DEFAULT -- //

default
{
    state_entry()
    {
        //sfp notecard
        PASSWORD = osGetNotecardLine("sfp", 0);
        ownKey = llGetKey();
        llListenRemove(listener);
    }

    listen(integer c, string nm, key id, string m)
    {
        debug("LISTEN: " +m +" (status= " +status +")");

        if (c == FARM_CHANNEL)
        {
            list tk = llParseString2List(m, ["|"], []);
            string cmd = llList2String(tk, 0);

            if (llList2String(tk, 1) == PASSWORD)
            {
                if ((cmd == "INV_AVAIL") && (llListFindList(sources, [llList2Key(tk,2)]) == -1))
                {
                    if ((status == "waitNewItem") || (status == "waitReqItem"))
                    {
                        sources += id;
                        debug("SOURCES:\n" +llDumpList2String(sources, "\n") +"\n* Checking: " +(string)id);
                        lookingFor = llList2String(tk, 3);
                        llRegionSay(FARM_CHANNEL, "INV_REQ|" +PASSWORD +"|" +(string)id +"|" +lookingFor);
                        status = "waitReqItem";
                        llSetTimerEvent(0.5);
                    }
                }
            }
        }
    }

    link_message(integer sender_num, integer num, string msg, key id)
    {
        debug("link_message: " + msg + " From:" + (string)sender_num);
        list tk = llParseString2List(msg, ["|"], []);
        string cmd = llList2String(tk, 0);

        if (cmd == "GET_PRODUCT")
        {
            sources = [];
            llListenRemove(listener);
            listener = llListen(FARM_CHANNEL, "", "", "");
            // GET-PRODUCT|PASSWORD|ITEM
            lookingFor = llList2String(tk, 2);
            // Assume product names are always 'AB xxx' eg SF Apples, DF Grapes etc.
            lookingFor = llGetSubString(lookingFor, 3, -1);
            llRegionSay(FARM_CHANNEL, "INV_QRY|" +PASSWORD +"|" +(string)ownKey +"|" +lookingFor);
            status = "waitNewItem";
            llSetTimerEvent(10);
        }
    }

    timer()
    {
        debug("TIMER_Status="+status);

        if (status == "waitNewItem")
        {
            llListenRemove(listener);
            llMessageLinked(LINK_SET, 0, "NO_PRODUCT|" +PASSWORD, NULL_KEY);
            status = "";
        }
        else if (status == "waitReqItem")
        {
            if (llGetInventoryType(lookingFor) != INVENTORY_NONE)
            {
                llListenRemove(listener);
                llMessageLinked(LINK_SET, 1, "PRODUCT_FOUND|" +PASSWORD +"|" +lookingFor, NULL_KEY);
                status = "";
                sources = [];
            }
            else
            {
                // Even though we got a reply from a store, the product never arrived so try again from a different store
                llRegionSay(FARM_CHANNEL, "INV_QRY|" +PASSWORD +"|" +(string)ownKey +"|" +lookingFor);
                status = "waitNewItem";
                llSetTimerEvent(10);
            }
        }
    }

    changed(integer change)
    {
        if (change & CHANGED_INVENTORY)
        {
            if (llGetInventoryType(lookingFor) != INVENTORY_NONE)
            {
                llListenRemove(listener);
                llMessageLinked(LINK_SET, 1, "PRODUCT_FOUND|" +PASSWORD +"|" +lookingFor, NULL_KEY);
                status = "";
                sources = [];
                llSetTimerEvent(0);
            }
        }

        llResetScript();
    }

}
