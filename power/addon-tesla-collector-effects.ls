// addon-tesla-collector-effects.lsl

string primLightning = "show_while_cooking";
integer linkNumLightning;

float vel;

integer getLinkNum(string name)
{
    integer i;

    for (i=1; i <=llGetNumberOfPrims(); i++)
        if (llGetLinkName(i) == name) return i;
    return -1;
}

lightningOn()
{
    // Play fx
    llPlaySound("fx", 1.0);
    // Make the lightning visible and glowing
    llSetLinkPrimitiveParamsFast(linkNumLightning,
            [
                PRIM_GLOW,
                ALL_SIDES,
                1.0,
                PRIM_COLOR,
                ALL_SIDES,
                <0.709, 0.655, 0.861>,
                0.5
            ]
        );
}

lightningOff()
{
    // Turn lightning transparent
    llSetLinkPrimitiveParamsFast(linkNumLightning,
            [
                PRIM_COLOR,
                ALL_SIDES,
                <0.749, 0.259, 0.929>,
                0.0
            ]
        );

    // Turn off glow
    llSetLinkPrimitiveParamsFast(linkNumLightning,
            [
                PRIM_GLOW,
                ALL_SIDES,
                0.0
            ]
        );
}

default
{
    state_entry()
    {
        // Turn off lightning
        linkNumLightning = getLinkNum(primLightning);
        lightningOff();
    }

    link_message(integer sender_num, integer num, string str, key id)
    {
        if (str == "LIGHTNING")
        {
            if (num == 1)
            {
                lightningOn();
                llSleep(1.5);
                lightningOff();
                llSleep(2.0);
                lightningOn();
                llSleep(1.5);
                lightningOff();
                 llSleep(2.0);
                lightningOn();
                llSleep(1.5);
                lightningOff();
            }
            else
            {
                lightningOff();
            }
        }
    }
}
