/* Copyright (C) 2019 Mr Goldberg
   This file is part of the Goldberg Emulator

   The Goldberg Emulator is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 3 of the License, or (at your option) any later version.

   The Goldberg Emulator is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with the Goldberg Emulator; if not, see
   <http://www.gnu.org/licenses/>.  */

#ifndef __INCLUDED_STEAM_BILLING_H__
#define __INCLUDED_STEAM_BILLING_H__

#include "base.h"

class Steam_Billing:
public ISteamBilling
{
    class Settings *settings{};
    class Networking *network{};
    class SteamCallResults *callback_results{};
    class SteamCallBacks *callbacks{};
    class RunEveryRunCB *run_every_runcb{};
    

    static void steam_network_callback(void *object, Common_Message *msg);
    static void steam_run_every_runcb(void *object);

    void steam_run_callback();
    void network_callback(const Common_Message *msg);

public:
    Steam_Billing(class Settings *settings, class Networking *network, class SteamCallResults *callback_results, class SteamCallBacks *callbacks, class RunEveryRunCB *run_every_runcb);
    ~Steam_Billing();

    bool _unknown_fn_1( ) override;
    bool _unknown_fn_2( ) override;
    bool _unknown_fn_3( ) override;
    bool _unknown_fn_4( ) override;
    bool _unknown_fn_5( ) override;
    bool _unknown_fn_6( ) override;
    bool _unknown_fn_7( ) override;
    bool _unknown_fn_8( ) override;
    bool _unknown_fn_9( ) override;
    bool _unknown_fn_10( ) override;
    bool _unknown_fn_11( ) override;
    bool _unknown_fn_12( ) override;
    bool _unknown_fn_13( ) override;
    bool _unknown_fn_14( ) override;
    bool _unknown_fn_15( ) override;
    bool _unknown_fn_16( ) override;
    bool _unknown_fn_17( ) override;
    bool _unknown_fn_18( ) override;
    bool _unknown_fn_19( ) override;

    int _unknown_fn_20( ) override;
    int _unknown_fn_21( ) override;
    int _unknown_fn_22( ) override;
    int _unknown_fn_23( ) override;
    int _unknown_fn_24( ) override;
    int _unknown_fn_25( ) override;
    int _unknown_fn_26( ) override;

    const char* _unknown_fn_27( ) override; // returns null string (str address is inside .rdata so it can't change at runtime)

    int _unknown_fn_28( ) override;

    int _unknown_fn_29( ) override; // mov eax, 2

    int _unknown_fn_30( ) override;
    int _unknown_fn_31( ) override;
    int _unknown_fn_32( ) override;
    int _unknown_fn_33( ) override;
    int _unknown_fn_34( ) override;
    int _unknown_fn_35( ) override;
    int _unknown_fn_36( ) override;
    int _unknown_fn_37( ) override;

    const char* _unknown_fn_38( ) override; // returns null string (str address is inside .rdata so it can't change at runtime)

    int _unknown_fn_39( ) override;
    int _unknown_fn_40( ) override;

    bool _unknown_fn_41( ) override;
    bool _unknown_fn_42( ) override;
    bool _unknown_fn_43( ) override;

};

#endif // __INCLUDED_STEAM_BILLING_H__
