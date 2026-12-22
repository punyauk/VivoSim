// animal-update-timer.lsl

// Twice-daily random trigger
// Picks two random times of day once, remembers them, and fires at them daily.

float    VERSION = 6.12;   // 4 December 2026
integer  RSTATE  = 1;      // RSTATE = 1 for release, 0 for beta, -1 for Release candidate

// If set to TRUE, will set the trigger times to 2 and 4 minutes from now (ignores/doesn't touch saved times)
integer DEBUGMODE = TRUE;

debug(string text)
{
	if (DEBUGMODE == TRUE) llOwnerSay("DEBUG:" + llToUpper(llGetScriptName()) + " " + text);
}

// ---------- CONFIG ----------
integer WINDOW_START = 28800;   // earliest possible time, seconds after 00:00 UTC (28800 = 08:00)
integer WINDOW_END   = 79200;   // latest possible time (79200 = 22:00)
integer MIN_GAP      = 3600;    // minimum seconds between the two triggers

integer t1;          // trigger time 1 (seconds into the UTC day)
integer t2;          // trigger time 2
integer nextIdx;     // which trigger is coming up next (1 or 2)


string fmt(integer s)
{
    integer h = s / 3600;
    integer m = (s % 3600) / 60;
    string hs = (string)h;
    string ms = (string)m;

	if (h < 10)
	{
		hs = "0" + hs;
	}

	if (m < 10)
	{
		ms = "0" + ms;
	}

	return hs + ":" + ms + " UTC";
}

generateTimes()
{
	integer span = WINDOW_END - WINDOW_START;
	integer gap = MIN_GAP;

	if (span < 2 * gap)
	{
		// window too small for the gap, ignore it
		gap = 0;
	}

	t1 = WINDOW_START + (integer)llFrand((float)span);
	integer tries = 0;

	do
	{
		t2 = WINDOW_START + (integer)llFrand((float)span);
		++tries;
	} while (llAbs(t2 - t1) < gap && tries < 100);

	if (t2 < t1)
	{
		integer tmp = t1; t1 = t2; t2 = tmp;
	}
}

debugTimes()
{
	integer now = llGetUnixTime();
	t1 = (now + 120) % 86400;   // 2 minutes from now
	t2 = (now + 240) % 86400;   // 4 minutes from now
}

integer loadTimes()
{
	string d = llLinksetDataRead("poll-times");

	if (llSubStringIndex(d, "RT:") != 0)
	{
		return FALSE;
	}

	list p = llParseString2List(d, ["RT:", ","], []);

	if (llGetListLength(p) != 2)
	{
		return FALSE;
	}

	integer a = llList2Integer(p, 0);
	integer b = llList2Integer(p, 1);

	if (a < 0 || a > 86399 || b < 0 || b > 86399)
	{
		return FALSE;
	}

	t1 = a;
	t2 = b;

	return TRUE;
}

saveTimes()
{
	llLinksetDataWrite("poll-times", "RT:" + (string)t1 + "," + (string)t2);
}

schedule()
{
	integer sod = llGetUnixTime() % 86400;   // seconds since 00:00 UTC
	integer d1 = t1 - sod;
	integer d2 = t2 - sod;

	if (d1 <= 1)
	{
		// already passed -> tomorrow
		d1 += 86400;
	}

	if (d2 <= 1)
	{
		d2 += 86400;
	}

	if (d1 < d2)
	{
		nextIdx = 1;
		llSetTimerEvent((float)d1);
	}
	else
	{
		nextIdx = 2;
		llSetTimerEvent((float)d2);
	}
}

doTrigger(integer which)
{
	debug("Trigger " + (string)which + " fired at " + llGetTimestamp());
	llMessageLinked(LINK_THIS, 1, "CHECK_UPDATER", "");
}


default
{
	state_entry()
	{
		if (DEBUGMODE)
		{
			//triggers at 2 and 4 minutes from now (ignores/doesn't touch saved times)
			debugTimes();
			llOwnerSay("DEBUG MODE: triggers at " + fmt(t1) + " and " + fmt(t2));
		}
		else
		{
			integer ok = FALSE;
			ok = loadTimes();

			if (!ok)
			{
				generateTimes();
				saveTimes();
			}

			debug("Scheduled for " + fmt(t1) + " and " + fmt(t2));
		}

		schedule();
	}

	on_rez(integer p)
	{
		llLinksetDataReset();
		llResetScript();
	}

	changed(integer c)
	{
		// re-sync the timer after a region restart
		if (c & CHANGED_REGION_START)
		{
			schedule();
		}

		if (c & CHANGED_OWNER)
		{
			llLinksetDataReset();
		}
	}

	timer()
	{
		doTrigger(nextIdx);
		schedule();   // recalculates from the real clock, so no drift builds up
	}
}
