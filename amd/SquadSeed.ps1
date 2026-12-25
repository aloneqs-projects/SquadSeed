$Host.UI.RawUI.WindowTitle = "Squad Seed"

$ProcessName = "SquadGame-Win64-Shipping"

$script:SeedModeEnabled = $false
$script:JobHandle = [IntPtr]::Zero
$script:CpuRate = 0
$script:AssignedProcesses = @{}

Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

public static class SquadSeedJob
{
	[StructLayout(LayoutKind.Sequential)]
	public struct CpuRateInfo
	{
		public uint ControlFlags;
		public uint CpuRate;
	}

	[DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern IntPtr CreateJobObject(IntPtr attributes, string name);

	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool SetInformationJobObject(
		IntPtr job,
		int infoClass,
		ref CpuRateInfo info,
		uint length
	);

	[DllImport("kernel32.dll", SetLastError = true)]
	static extern IntPtr OpenProcess(uint access, bool inherit, int pid);

	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
	
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool CloseHandle(IntPtr handle);

	private delegate bool HandlerRoutine(uint controlType);

	private static IntPtr exitJob = IntPtr.Zero;
	private static bool handlerRegistered = false;
	private static HandlerRoutine handler = HandleConsoleEvent;

	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool SetConsoleCtrlHandler(HandlerRoutine callback, bool add);
	
	public static void RegisterExitHandler(IntPtr job)
	{
		exitJob = job;
		
		if (!SetConsoleCtrlHandler(handler, true))
			throw new Win32Exception(Marshal.GetLastWin32Error());

		handlerRegistered = true;
	}

	public static void UnregisterExitHandler()
	{
		if (handlerRegistered)
		{
			SetConsoleCtrlHandler(handler, false);
			handlerRegistered = false;
		}

		exitJob = IntPtr.Zero;
	}

	private static bool HandleConsoleEvent(uint controlType)
	{
		if (controlType != 2 && controlType != 5 && controlType != 6)
			return false;

		IntPtr job = exitJob;

		if (job != IntPtr.Zero)
		{
			try
			{
				SquadSeedAudio.Restore();
			}
			catch
			{
			}

			try 
			{
				RemoveLimit(job);
			}
			catch
			{
			}
			CloseHandle(job);
			exitJob = IntPtr.Zero;
			handlerRegistered = false;
		}
		return true;
	}

	public static IntPtr Create()
	{
		IntPtr job = CreateJobObject(IntPtr.Zero, null);

		if (job == IntPtr.Zero)
			throw new Win32Exception(Marshal.GetLastWin32Error());

		return job;
	}

	public static void SetLimit(IntPtr job, uint rate)
	{
		CpuRateInfo info = new CpuRateInfo();
		info.ControlFlags = 0x5;
		info.CpuRate = rate;

		if (!SetInformationJobObject(job, 15, ref info, 8))
			throw new Win32Exception(Marshal.GetLastWin32Error());
	}

	public static void Assign(IntPtr job, int pid)
	{
		IntPtr process = OpenProcess(0x101, false, pid);

		 if (process == IntPtr.Zero)
			throw new Win32Exception(Marshal.GetLastWin32Error());

		try
		{
			if (!AssignProcessToJobObject(job, process))
				throw new Win32Exception(Marshal.GetLastWin32Error());
		}
		finally
		{
			CloseHandle(process);
		}
	}

	public static void RemoveLimit(IntPtr job)
	{
		CpuRateInfo info = new CpuRateInfo();
		info.ControlFlags = 0;
		info.CpuRate = 0;

		if (!SetInformationJobObject(job, 15, ref info, 8))
			throw new Win32Exception(Marshal.GetLastWin32Error());
	}

	public static void Close(IntPtr job)
	{
		 if (job != IntPtr.Zero)
			CloseHandle(job);
	}
}
public static class SquadSeedAudio
{
	private class SavedSession
	{
		public ISimpleAudioVolume Volume;
		public bool WasMuted;
	}

	private static readonly System.Collections.Generic.List<SavedSession> Saved = new System.Collections.Generic.List<SavedSession>();
	
	private static readonly Guid EnumeratorClass = new Guid("BCDE0395-E52F-467C-8E3D-C4579291692E");
	private static readonly Guid ManagerId = new Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F");

	public static int MuteProcesses(int[] processIds)
	{
		if (Saved.Count > 0)
			throw new InvalidOperationException("Sesje audio są już zarządzane.");

		var targets = new System.Collections.Generic.HashSet<int>(processIds);
		var enumerator = (IMMDeviceEnumerator)Activator.CreateInstance(Type.GetTypeFromCLSID(EnumeratorClass));

		int muted = 0;

		try
		{
			IMMDeviceCollection devices;
			enumerator.EnumAudioEndpoints(0,1,out devices);
			
			uint deviceCount;
			devices.GetCount(out deviceCount);


			for (uint i = 0; i < deviceCount; i++)
			{
				IMMDevice device;
				devices.Item(i, out device);

				object managerObject;
				Guid managerId = ManagerId;
				device.Activate(ref managerId, 23, IntPtr.Zero, out managerObject);
				
				var manager = (IAudioSessionManager2)managerObject;
				
				IAudioSessionEnumerator sessions;
				manager.GetSessionEnumerator(out sessions);

				int sessionCount;
				sessions.GetCount(out sessionCount);
	
				for (int j = 0; j < sessionCount; j++)
				{
					IAudioSessionControl session;
					sessions.GetSession(j, out session);

					var control = session as IAudioSessionControl2;

					if (control == null)
						continue;

					uint pid;
					control.GetProcessId(out pid);

					if (!targets.Contains((int)pid))
						continue;
					
					var volume = session as ISimpleAudioVolume;

					if (volume == null)
						continue;
					
					bool wasMuted;
					volume.GetMute(out wasMuted);
					
					Saved.Add(new SavedSession
					{
						Volume = volume,
						WasMuted = wasMuted
					});

					Guid context = Guid.Empty;
					volume.SetMute(true, ref context);
					muted++;
				}
			}

			return muted;
		}
		catch
		{
			Restore();
			throw;
		}
	}

	public static void Restore()
	{
		Exception firstError = null;
		
		foreach (var session in Saved)
		{
			try
			{
				Guid context = Guid.Empty;
				session.Volume.SetMute(session.WasMuted, ref context);
			}
			catch (Exception ex)
			{
				if (firstError == null)
					firstError = ex;
			}
		}

		Saved.Clear();
		if (firstError != null)
			throw firstError;
	}

	[ComImport]
	[Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface IMMDeviceCollection
	{
    		void GetCount(out uint count);
    		void Item(uint index, out IMMDevice device);
	}

	[ComImport]
	[Guid("A95664D2-9614-4F35-A746-DE8DB63617E6")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface IMMDeviceEnumerator
	{
		void EnumAudioEndpoints(int flow, int stateMask, out IMMDeviceCollection devices);
		void GetDefaultAudioEndpoint(int flow, int role, out IMMDevice device);
		void GetDevice([MarshalAs(UnmanagedType.LPWStr)] string id, out IMMDevice device);
		void RegisterEndpointNotificationCallback(IntPtr callback);
		void UnregisterEndpointNotificationCallback(IntPtr callback);
	}

	[ComImport]
	[Guid("D666063F-1587-4E43-81F1-B948E807363F")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface IMMDevice
	{
		void Activate(ref Guid iid, uint clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object instance);
		void OpenPropertyStore(int access, out IntPtr properties);
		void GetId(out IntPtr id);
		void GetState(out int state);
	}

	[ComImport]
	[Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface IAudioSessionManager2
	{
		void GetAudioSessionControl(IntPtr guid, uint flags, out IAudioSessionControl control);
		void GetSimpleAudioVolume(IntPtr guid, uint flags, out ISimpleAudioVolume volume);
		void GetSessionEnumerator(out IAudioSessionEnumerator sessions);
		void RegisterSessionNotification(IntPtr notification);
		void UnregisterSessionNotification(IntPtr notification);
		void RegisterDuckNotification(string id, IntPtr notification);
		void UnregisterDuckNotification(IntPtr notification);
	}

	[ComImport]
	[Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface IAudioSessionEnumerator
	{
		void GetCount(out int count);
		void GetSession(int index, out IAudioSessionControl session);
	}

	[ComImport]
	[Guid("F4B1A599-7266-4319-A8CA-E70ACB11E8CD")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface IAudioSessionControl
	{
		void GetState(out int state);
		void GetDisplayName(out IntPtr name);
		void SetDisplayName(string name, ref Guid context);
		void GetIconPath(out IntPtr path);
		void SetIconPath(string path, ref Guid context);
		void GetGroupingParam(out Guid grouping);
		void SetGroupingParam(ref Guid grouping, ref Guid context);
		void RegisterAudioSessionNotification(IntPtr notification);
		void UnregisterAudioSessionNotification(IntPtr notification);
	}

	[ComImport]
	[Guid("BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface IAudioSessionControl2
	{
		void GetState(out int state);
		void GetDisplayName(out IntPtr name);
		void SetDisplayName(string name, ref Guid context);
		void GetIconPath(out IntPtr path);
		void SetIconPath(string path, ref Guid context);
		void GetGroupingParam(out Guid grouping);
		void SetGroupingParam(ref Guid grouping, ref Guid context);
		void RegisterAudioSessionNotification(IntPtr notification);
		void UnregisterAudioSessionNotification(IntPtr notification);
		void GetSessionIdentifier(out IntPtr id);
		void GetSessionInstanceIdentifier(out IntPtr id);
		void GetProcessId(out uint pid);
		void IsSystemSoundsSession();
	}

	
	[ComImport]
	[Guid("87CE5498-68D6-44E5-9215-6DA47EF883D8")]
	[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
	private interface ISimpleAudioVolume
	{
		void SetMasterVolume(float level, ref Guid context);
		void GetMasterVolume(out float level);
		void SetMute(bool mute, ref Guid context);
		void GetMute(out bool mute);
	}
}
'@

if (-not ("SquadSeedAudio" -as [type])) {
    Write-Host ""
    Write-Host "SQUAD SEED AUDIO - COMPILATION ERRORS" -ForegroundColor Red
    Write-Host "----------------------------------------" -ForegroundColor Red

    $Error | Select-Object -First 10 | ForEach-Object {
        Write-Host $_.ToString() -ForegroundColor Yellow
        Write-Host $_.Exception.Message -ForegroundColor Red
        Write-Host ""
    }

    Read-Host "Wyslij mi te bledy i nacisnij Enter"
    exit
}

function Get-SquadProcesses {
	@(Get-Process -Name $ProcessName -ErrorAction SilentlyContinue)
}

function Get-AmdStatus {
	$Processes = @(Get-SquadProcesses)

	$GPUs = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
		Where-Object {
			$_.Name -match "AMD|Radeon" -and
			$_.Name -notmatch "Microsoft Basic|Virtual|Remote"
		)} | Sort-Object AdapterRam -Descending

	$GPU = $GPUs | Select-Object -First 1

	if (-not $GPU) {
		Write-Host "AMD GPU not detected." -ForegroundColor Red
		return
	}

	Write-Host ""
	Write-Host "AMD GPU STATUS" -ForegroundColor Cyan
	Write-Host "------------------------------"
	Write-Host "GPU: $($GPU.Name)"
	if ($Processes.Count -eq 0) {
		Write-Host "GPU Usage: N/A"
		Write-Host "VRAM (Squad): N/A"
		Write-Host "VRAM (GPU): N/A"
	}
	else {
		try {
			$PIDRegex = ($Processes | ForEach-Object { [string]$_.Id }) -join "|"

			$MemorySamples = @(
				(Get-Counter '\GPU Process Memory(*)\Dedicated Usage' -ErrorAction Stop).CounterSamples |
					Where-Object {
						$_.InstanceName -match "pid_($PIDRegex)_" -and
						$_.CookedValue -gt 0
					}
			)

			$PrimarySample = $MemorySamples |
				Sort-Object CookedValue -Descending |
					Select-Object -First 1

			if (-not $PrimarySample) {
				throw "Pamiec GPU dla Squada niedostepna."
			}
			$LUIDMatch = [regex]::Match(
				$PrimarySample.InstanceName,
				'luid_0x[0-9a-fA-F]+_0x[0-9a-fA-F]+'
			)

			if (-not $LUIDMatch.Success) {
				throw "Adapter GPU nie zostal zidentyfikowany"
			}

			$LUID = $LUIDMatch.Value
			$LUIDRegex = [regex]::Escape($LUID)
			
			$SquadVRAM = (
				$MemorySamples |
					Where-Object { $_.InstanceName -match $LUIDRegex } |
					Measure-Object -Property CookedValue -Sum
			).Sum

			$EngineSamples = @(
				(Get-Counter '\GPU Engine(*)\Utilization Percentage' -ErrorAction Stop).CounterSamples |
					Where-Object {
						$_.InstanceName -match "pid_($PIDRegex)_" -and
						$_.InstanceName -match $LUIDRegex -and
						$_.InstanceName -match "engtype_3d"
					}
			)

			$GPUUsage = (
				$EngineSamples |
					Measure-Object -Property CookedValue -Sum
			).Sum

			$GPUUsage = [math]::Min(100, $GPUUsage)

			$AdapterSamples = @(
				(Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage' -ErrorAction Stop).CounterSamples |
					Where-Object { $_.InstanceName -match $LUIDRegex }
			)

			$AdapterVRAM = (
				$AdapterSamples |
					Measure-Object -Property CookedValue -Sum
			).Sum

			Write-Host "Usage: $([math]::Round($GPUUsage, 2))%"
			Write-Host "VRAM (Squad): $([math]::Round($SquadVRAM / 1GB, 2)) GiB"
			Write-Host "VRAM (GPU): $([math]::Round($AdapterVRAM / 1GB, 2)) GiB"
		}
		catch {
			Write-Host "GPU Usage: N/A" -ForegroundColor Yellow
			Write-Host "VRAM (Squad): N/A" -ForegroundColor Yellow
			Write-Host "VRAM (GPU): N/A" -ForegroundColor Yellow
			Write-Host "GPU monitoring error: $($_.Exception.Message)" -ForegroundColor DarkYellow
		}
	}

	Write-Host ""
	Write-Host "Limiter GPU zostanie dodany w kolejnej aktualizacji!" -ForegroundColor DarkYellow
	Write-Host "Wybaczcie mi to, lecz chodzi o zagwarantowanie waszego bezpieczenstwa! :)" -ForegroundColor DarkYellow
	Write-Host ""
}

function Sync-SeedProcesses {
	if (-not $script:SeedModeEnabled) {
		return 0
	}

	$Processes = Get-SquadProcesses
	$AssignedCount = 0

	foreach ($Process in $Processes) {
		$PIDKey = [string]$Process.Id
		
		if ($script:AssignedProcesses.ContainsKey($PIDKey)) {
			continue
		}

		try {
			[SquadSeedJob]::Assign($script:JobHandle, $Process.Id)

			$script:AssignedProcesses[$PIDKey] = $true
			$AssignedCount++
		}

		catch {
			Write-Host "Nie udalo sie przypisac PID $PIDKey do Job Object." -ForegroundColor Red
			Write-Host $_.Exception.Message -ForegroundColor Yellow
			Write-Host "Wyslij to Alonqowi na PV :)" -ForegroundColor DarkYellow
		}
	}

	return $AssignedCount

}

function Get-SystemInfo {
	$OS = Get-CimInstance Win32_OperatingSystem
	$GPUs = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
		Where-Object {
			$_.Name -notmatch "Virtual|Meta|Indirect Display|Remote Display"
	})

	Write-Host ""
   	Write-Host "Specs" -ForegroundColor Cyan
   	Write-Host "------------------------------"
   	Write-Host "OS: $($OS.Caption)"
   	Write-Host "Wersja: $($OS.Version)"
   	Write-Host ""
	Write-Host "GPU:"
    
   	 foreach ($GPU in $GPUs) {
     	   	Write-Host "  $($GPU.Name)"
 	}

  	  Write-Host ""
}

function Get-SystemStatus {
	Clear-Host
	Show-Header

	Get-SystemInfo
	Get-AmdStatus

	Sync-SeedProcesses | Out-Null
	$Processes = Get-SquadProcesses	

	Write-Host "SQUAD STATUS" -ForegroundColor Cyan
	Write-Host "------------------------------"

	if ($script:SeedModeEnabled) {
		Write-Host "Seed Mode: ON" -ForegroundColor Green
		Write-Host "CPU limit: $($script:CpuRate / 100)%"
		Write-Host "Assigned processes: $($script:AssignedProcesses.Count)"
	}
	else {
		Write-Host "Seed Mode: OFF" -ForegroundColor Yellow
	}

	if ($Processes.Count -eq 0) {
		Write-Host "Wlacz squada ciumcioku." -ForegroundColor Yellow
	}
	else {
		foreach ($Process in $Processes) {
		Write-Host "Process: $($Process.ProcessName)"
		Write-Host "PID: $($Process.Id)"
		Write-Host "Priorytet: $($Process.PriorityClass)"
		Write-Host "^ to rowniez postaram sie zwalczyc w nastepnej aktualizacji :P" -ForegroundColor DarkYellow
		Write-Host "CPU time: $($Process.TotalProcessorTime)"
		Write-Host ""
		}
	}

	Write-Host "------------------------------"
	Write-Host ""
	Read-Host "Wcisnij enter by powrocic"
}

function Show-Header {
	Clear-Host
	Write-Host "================================="
	Write-Host "            SQUAD SEED"
	Write-Host "================================="
	Write-Host ""
}

function Enable-SeedMode {
	Clear-Host
	Show-Header
	
	if ($script:SeedModeEnabled) {
		Write-Host "Seed Mode jest juz aktywny." -ForegroundColor Yellow
		Read-Host "Wcisnij enter by powrocic"
		return
	}

	$Processes = Get-SquadProcesses

	if ($Processes.Count -eq 0) {
		Write-Host "Wlacz Squada, ciumcioku." -ForegroundColor Red
		Read-Host "Wcisnij enter by powrocic"
		return
	}

	try {
		$LogicalProcessors = (Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors
		$script:CpuRate = [uint32][math]::Max(1, [math]::Round(7500 / $LogicalProcessors))

		$script:JobHandle = [SquadSeedJob]::Create()
		[SquadSeedJob]::SetLimit($script:JobHandle, $script:CpuRate)
		[SquadSeedJob]::RegisterExitHandler($script:JobHandle)

		$script:SeedModeEnabled = $true
		$Assigned = Sync-SeedProcesses

		if ($Assigned -eq 0) {
			throw "Nie udalo sie przypisac zadnego procesu Squada."
		}

		$AudioProcesses = @(Get-SquadProcesses | ForEach-Object { [int]$_.Id })
		
		if ($AudioProcesses.Count -gt 0) {
			[SquadSeedAudio]::MuteProcesses([int[]]$AudioProcesses)
		}

		Write-Host "Seed Mode aktywowany." -ForegroundColor Green
		Write-Host "CPU limit: $($script:CpuRate / 100)% calego CPU"
		Write-Host "Logical Processors: $LogicalProcessors"
		Write-Host "Przypisane procesy: $($script:AssignedProcesses.Count)" 
	}
	catch {
		Write-Host "Blad aktywacji: $($_.Exception.Message)" -ForegroundColor Red
		
		if ($script:JobHandle -ne [IntPtr]::Zero) {
			try {
				[SquadSeedJob]::UnregisterExitHandler()
			}
			catch {
				Write-Host "Nie udalo sie wyrejestrowac Exit Handler." -ForegroundColor Red
			}

			try {
				[SquadSeedJob]::RemoveLimit($script:JobHandle)
			}
			catch {
				Write-Host "Nie udalo sie usunac limitu: $($_.Exception.Message)" -ForegroundColor Red
			}

			try {
				[SquadSeedJob]::Close($script:JobHandle)
			}
			catch {
				Write-Host "Nie udalo sie zamknac Job Object." -ForegroundColor Red
			}
		}

		$script:JobHandle = [IntPtr]::Zero
		$script:SeedModeEnabled = $false
		$script:AssignedProcesses.Clear()
	}

	Read-Host "Wcisnij enter by powrocic"
}

function Disable-SeedMode {
	Clear-Host
	Show-Header
	if (-not $script:SeedModeEnabled) {
		Write-Host "Seed Mode nie jest aktywny." -ForegroundColor Yellow
		Read-Host "Nacisnij Enter, aby powrocic"
		return
	}

	try {
		[SquadSeedAudio]::Restore()
		Write-Host "Audio gry przywrocone." -ForegroundColor Green
	}
	catch {
		Write-Host "Przywracanie audio gry się wykrzaczyło: $($_.Exception.Message)" -ForegroundColor Red
	}

	try {
		[SquadSeedJob]::RemoveLimit($script:JobHandle)
		[SquadSeedJob]::UnregisterExitHandler()
		[SquadSeedJob]::Close($script:JobHandle)

		$script:JobHandle = [IntPtr]::Zero
		$script:AssignedProcesses.Clear()
		$script:CpuRate = 0
		$script:SeedModeEnabled = $false

		Write-Host "CPU limit usuniety." -ForegroundColor Green
		Write-Host "Seed Mode dezaktywowany." -ForegroundColor Green
	}
	catch {
		Write-Host "Blad podczas wylaczania: $($_.Exception.Message)" -ForegroundColor Red
		Write-Host "Job Object pozostaje aktywny. Sprobuj ponownie" -ForegroundColor Yellow
	}

	Read-Host "Wcisnij enter by powrocic"
}

while ($true) {
	Show-Header

	Write-Host "     [1] WLACZ SEED MODE"
	Write-Host "     [2] WYLACZ SEED MODE"
	Write-Host "     [3] STATUS SYSTEMU"
	Write-Host "     [4] EXIT"
	Write-Host ""
	Write-Host "================================="

	$Choice = Read-Host "WYBIERZ OPCJE"

	switch ($Choice) {
		"1" { Enable-SeedMode }
		"2" { Disable-SeedMode }
		"3" { Get-SystemStatus }
		"4" { 
			if ($script:SeedModeEnabled) {
				Disable-SeedMode
			}
			exit
		}
		default {
			Write-Host ""
			Write-Host "1,2,3 lub 4 to nie takie trudne" -ForegroundColor Red
			Start-Sleep -Seconds 3
		}
	}
}
