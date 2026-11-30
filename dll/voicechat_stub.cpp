/* Copyright (C) 2019 Mr Goldberg
   This file is part of the Goldberg Emulator

   This program is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 3 of the License, or (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public License
   along with this program; if not, write to the Free Software Foundation,
   Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301, USA.  */

#include "dll/voicechat.h"

#if defined(GSE_DISABLE_VOICE)

VoiceChat::~VoiceChat() = default;

bool VoiceChat::InitVoiceSystem()
{
    return false;
}

void VoiceChat::ShutdownVoiceSystem()
{
}

bool VoiceChat::StartVoiceRecording()
{
    return false;
}

void VoiceChat::StopVoiceRecording()
{
}

bool VoiceChat::StartVoicePlayback()
{
    return false;
}

void VoiceChat::StopVoicePlayback()
{
}

EVoiceResult VoiceChat::GetAvailableVoice(uint32_t *pcbCompressed)
{
    if (pcbCompressed) *pcbCompressed = 0;
    return k_EVoiceResultNoData;
}

EVoiceResult VoiceChat::GetVoice(bool, void *, uint32_t, uint32_t *nBytesWritten)
{
    if (nBytesWritten) *nBytesWritten = 0;
    return k_EVoiceResultNoData;
}

EVoiceResult VoiceChat::DecompressVoice(const void *, uint32_t, void *, uint32_t,
    uint32_t *nBytesWritten, uint32_t)
{
    if (nBytesWritten) *nBytesWritten = 0;
    return k_EVoiceResultNoData;
}

void VoiceChat::QueueAudioPlayback(uint64_t, const uint8_t *, size_t)
{
}

bool VoiceChat::IsVoiceSystemInitialized() const
{
    return false;
}

bool VoiceChat::IsRecordingActive() const
{
    return false;
}

bool VoiceChat::IsPlaybackActive() const
{
    return false;
}

#endif
