string title = "Weather Report";

list weatherReport;


string GetValue(string desc,list weather)
{
	string value;

	integer i = llListFindList(weather, [desc]);

	if (i != -1)
	{
		value = llList2String(weather, i + 1);
	}
	else
	{
		value = "unknown";
	}

	return value;
}

setMessage(string mesg)
{
	integer FACE = 0;
	string fontSizeTitle = "36";
	string fontSizeText = "26";

	string CommandList = "";
	CommandList = osMovePen(CommandList, 15, 55);
	CommandList += "FontSize "+ fontSizeTitle +";";
	CommandList = osDrawText(CommandList, title);

	CommandList = osMovePen(CommandList, 50, 150);
	CommandList += "FontSize "+ fontSizeText +";";
	CommandList = osDrawText(CommandList, mesg);

	osSetDynamicTextureDataBlendFace( "", "vector", CommandList, "width:512,height:512", FALSE, 2, 0, 255, FACE );
}


default
{
	state_entry()
	{
		llSetTimerEvent(1.0);
	}

	timer()
	{
		string weatherKind;

		weatherReport = wolfGetRegionWeather();
		string ambient = GetValue("amb", weatherReport);
		string kind    = GetValue("kind", weatherReport);
		integer level  = (integer)GetValue("level", weatherReport);
		integer aurora = (integer)GetValue("aurora", weatherReport);

		if (kind != "clear")
		{
			switch (level)
			{
				case 1:
				{
					weatherKind = "light " + kind;
					break;
				}
				case 2:
				{
					weatherKind = "moderate " + kind;
					break;
				}
				case 3:
				{
					weatherKind = "heavy " + kind;
					break;
				}
				case 4:
				{
					if (kind == "rain")
						weatherKind = "torrential " + kind;
					else
						weatherKind = kind + " blizzard";
					break;
				}
				default:
				{
					weatherKind = "unknown";
				}
			}
		}
		else
		{
			weatherKind = "clear";
		}

		setMessage(weatherKind);

		llSetTimerEvent(180.0);
	}

}
