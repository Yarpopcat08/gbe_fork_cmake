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

#ifndef __INCLUDED_STEAM_MUSICREMOTE_H__
#define __INCLUDED_STEAM_MUSICREMOTE_H__

#include "base.h"

class Steam_MusicRemote :
public ISteamMusicRemote
{
public:
	// Service Definition
 	bool RegisterSteamMusicRemote( const char *pchName ) override;
 	bool DeregisterSteamMusicRemote() override;
	bool BIsCurrentMusicRemote() override;
	bool BActivationSuccess( bool bValue ) override;

	bool SetDisplayName( const char *pchDisplayName ) override;
	bool SetPNGIcon_64x64( void *pvBuffer, uint32 cbBufferLength ) override;
	
	// Abilities for the user interface
	bool EnablePlayPrevious(bool bValue) override;
	bool EnablePlayNext( bool bValue ) override;
	bool EnableShuffled( bool bValue ) override;
	bool EnableLooped( bool bValue ) override;
	bool EnableQueue( bool bValue ) override;
	bool EnablePlaylists( bool bValue ) override;

	// Status
 	bool UpdatePlaybackStatus( AudioPlayback_Status nStatus ) override;
	bool UpdateShuffled( bool bValue ) override;
	bool UpdateLooped( bool bValue ) override;
	bool UpdateVolume( float flValue ) override; // volume is between 0.0 and 1.0

	// Current Entry
	bool CurrentEntryWillChange() override;
	bool CurrentEntryIsAvailable( bool bAvailable ) override;
	bool UpdateCurrentEntryText( const char *pchText ) override;
	bool UpdateCurrentEntryElapsedSeconds( int nValue ) override;
	bool UpdateCurrentEntryCoverArt( void *pvBuffer, uint32 cbBufferLength ) override;
	bool CurrentEntryDidChange() override;

	// Queue
	bool QueueWillChange() override;
	bool ResetQueueEntries() override;
	bool SetQueueEntry( int nID, int nPosition, const char *pchEntryText ) override;
	bool SetCurrentQueueEntry( int nID ) override;
	bool QueueDidChange() override;

	// Playlist
	bool PlaylistWillChange() override;
	bool ResetPlaylistEntries() override;
	bool SetPlaylistEntry( int nID, int nPosition, const char *pchEntryText ) override;
	bool SetCurrentPlaylistEntry( int nID ) override;
	bool PlaylistDidChange() override;
};

#endif // __INCLUDED_STEAM_MUSICREMOTE_H__
