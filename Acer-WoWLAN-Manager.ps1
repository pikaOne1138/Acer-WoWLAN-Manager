# Windows PowerShell 5.1 / PowerShell 7, administrator. N50-620 R01-A4 only.
[CmdletBinding()]
param([ValidateSet('Enable','Status','Verify','Restore')][string]$Action='Enable', [string]$Backup)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$dir=Join-Path $root 'backups'
$logs=Join-Path $root 'logs'
New-Item -ItemType Directory -Force -Path $dir,$logs | Out-Null
$stamp=(Get-Date -Format 'yyyyMMdd-HHmmss-fff')
$log=Join-Path $logs "$stamp-$Action.log"
function Say([string]$s) { Write-Host $s; Add-Content -LiteralPath $log -Value "$(Get-Date -Format o) $s" -Encoding UTF8 }
$name='PchSetup'; $guid='{4570B7F1-ADE8-4943-8DC3-406472842384}'; $length=1729; $offset=14
function Hash([byte[]]$b) { $h=[Security.Cryptography.SHA256]::Create(); try { [BitConverter]::ToString($h.ComputeHash($b)).Replace('-','').ToLowerInvariant() } finally { $h.Dispose() } }
try {
 $principal=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
 if(-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Run in an elevated Windows PowerShell.'}
 $cs=Get-CimInstance Win32_ComputerSystem; $board=Get-CimInstance Win32_BaseBoard; $bios=Get-CimInstance Win32_BIOS
 if($cs.Manufacturer.Trim() -ne 'Acer' -or $cs.Model.Trim() -ne 'Nitro N50-620' -or $board.Product.Trim() -ne 'Nitro N50-620' -or $bios.SMBIOSBIOSVersion.Trim() -ne 'R01-A4'){throw 'Model/BIOS mismatch; no write allowed.'}
 $machine=(Get-CimInstance Win32_ComputerSystemProduct).UUID
 if([string]::IsNullOrWhiteSpace($machine)){throw 'Cannot identify this machine.'}
 Say "Model=$($cs.Model); BIOS=$($bios.SMBIOSBIOSVersion); Action=$Action"
 if(-not ('AcerNvramV1' -as [type])) {
 Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
public static class AcerNvramV1 {
 [StructLayout(LayoutKind.Sequential)] struct Luid { public uint Low; public int High; }
 [StructLayout(LayoutKind.Sequential)] struct TP { public uint Count; public Luid Id; public uint Attr; }
 [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
 [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
 [DllImport("advapi32.dll",SetLastError=true)] static extern bool OpenProcessToken(IntPtr p,uint a,out IntPtr t);
 [DllImport("advapi32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern bool LookupPrivilegeValue(string s,string n,out Luid l);
 [DllImport("advapi32.dll",SetLastError=true)] static extern bool AdjustTokenPrivileges(IntPtr t,bool d,ref TP p,uint n,IntPtr prev,IntPtr ret);
 [DllImport("kernel32.dll",EntryPoint="GetFirmwareEnvironmentVariableExW",CharSet=CharSet.Unicode,ExactSpelling=true,SetLastError=true)] static extern uint GetVar(string n,string g,[Out] byte[] b,uint z,out uint a);
 [DllImport("kernel32.dll",EntryPoint="SetFirmwareEnvironmentVariableExW",CharSet=CharSet.Unicode,ExactSpelling=true,SetLastError=true)] static extern bool SetVar(string n,string g,byte[] b,uint z,uint a);
 const string Name="PchSetup", Guid="{4570B7F1-ADE8-4943-8DC3-406472842384}";
 public class Snapshot { public byte[] Data; public uint Attributes; }
 public static void EnablePrivilege(){
  IntPtr t; if(!OpenProcessToken(GetCurrentProcess(),0x28,out t)) throw new Win32Exception(Marshal.GetLastWin32Error());
  try { Luid l; if(!LookupPrivilegeValue(null,"SeSystemEnvironmentPrivilege",out l)) throw new Win32Exception(Marshal.GetLastWin32Error());
   TP p=new TP(); p.Count=1;p.Id=l;p.Attr=2;
   bool ok=AdjustTokenPrivileges(t,false,ref p,0,IntPtr.Zero,IntPtr.Zero);int e=Marshal.GetLastWin32Error();if(!ok||e!=0)throw new Win32Exception(e);
  } finally { CloseHandle(t); }
 }
 public static Snapshot Read(){byte[] b=new byte[65536];uint a;uint n=GetVar(Name,Guid,b,(uint)b.Length,out a);if(n==0)throw new Win32Exception(Marshal.GetLastWin32Error());Array.Resize(ref b,(int)n);return new Snapshot{Data=b,Attributes=a};}
 public static void WriteOne(Snapshot expected,byte value){
  if(expected.Data.Length!=1729||expected.Attributes!=7||value>1||expected.Data[14]>1)throw new InvalidOperationException("Unsupported variable layout/attributes/value");
  Snapshot now=Read(); if(now.Attributes!=expected.Attributes||!Equal(now.Data,expected.Data))throw new InvalidOperationException("Variable changed since preflight; stopped");
  if(now.Data[14]==value)return; byte[] next=(byte[])now.Data.Clone();next[14]=value;
  if(!SetVar(Name,Guid,next,(uint)next.Length,now.Attributes))throw new Win32Exception(Marshal.GetLastWin32Error());
  Snapshot after=Read();if(after.Attributes!=now.Attributes||!Equal(after.Data,next))throw new InvalidOperationException("Write returned success but verification failed; do not retry blindly");
 }
 static bool Equal(byte[] a,byte[] b){if(a.Length!=b.Length)return false;for(int i=0;i<a.Length;i++)if(a[i]!=b[i])return false;return true;}
}
'@
 }
 [AcerNvramV1]::EnablePrivilege()
 $snap=[AcerNvramV1]::Read()
 Say ("PchSetup length={0}; attributes=0x{1:X}; SHA256={2}" -f $snap.Data.Length,$snap.Attributes,(Hash $snap.Data))
 if($snap.Data.Length -ne $length){throw 'Unexpected variable size. No write.'}
 Say ("WoWLAN 0x0E=0x{0:X2}; DeepSx 0x0F=0x{1:X2}" -f $snap.Data[14],$snap.Data[15])
 if($Action -eq 'Status'){return}
 if($Action -eq 'Verify'){if($snap.Data[14] -eq 1){Say 'Setting is enabled. Actual S3 wake still needs testing.'}else{Say 'Setting is not enabled.'};return}
 if($snap.Attributes -ne 7){throw 'Attributes are not exactly NV+BS+RT (0x07). No write.'}
 if($snap.Data[14] -notin 0,1 -or $snap.Data[15] -notin 0,1){throw 'Unexpected setting value. No write.'}
 $target=[byte]1
 if($Action -eq 'Restore'){
  if(-not $Backup){throw 'Restore requires -Backup pointing to the original metadata.json.'}
  $meta=Get-Content -LiteralPath $Backup -Raw | ConvertFrom-Json
  $bin=Join-Path (Split-Path -Parent (Resolve-Path -LiteralPath $Backup).Path) 'PchSetup-original.bin'
  $old=[IO.File]::ReadAllBytes($bin)
  if($meta.machine -ne $machine -or $meta.model -ne $cs.Model -or $meta.bios -ne 'R01-A4' -or $meta.name -ne $name -or $meta.guid -ne $guid -or $meta.attributes -ne $snap.Attributes -or $old.Length -ne $length -or (Hash $old) -ne $meta.sha256 -or $old[14] -notin 0,1){throw 'Backup identity/integrity mismatch.'}
  $target=$old[14]
 }
 if($snap.Data[14] -eq $target){Say 'Already at target value. No write.';return}
 # Fail closed if encryption status cannot be determined.
 $vol=Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop
 if($null -eq $vol){throw 'Cannot determine OS volume encryption state.'}
 Say "OS volume: VolumeStatus=$($vol.VolumeStatus); ProtectionStatus=$($vol.ProtectionStatus)"
 if($vol.VolumeStatus -ne 'FullyDecrypted'){
  if((Read-Host 'Encrypted volume: confirm that you have verified an offline recovery key. Type RECOVERY-READY') -cne 'RECOVERY-READY'){throw 'Recovery key not confirmed. No write.'}
 }
 $bdir=Join-Path $dir "$stamp-$Action";New-Item -ItemType Directory -Path $bdir | Out-Null
 $file=Join-Path $bdir 'PchSetup-original.bin';[IO.File]::WriteAllBytes($file,$snap.Data)
 $meta=[ordered]@{machine=$machine;model=$cs.Model;bios='R01-A4';name=$name;guid=$guid;attributes=$snap.Attributes;length=$snap.Data.Length;sha256=(Hash $snap.Data);original=$snap.Data[14];target=$target;timestamp=(Get-Date -Format o)}
 $mp=Join-Path $bdir 'metadata.json';$meta|ConvertTo-Json|Set-Content -LiteralPath $mp -Encoding UTF8
 if((Hash ([IO.File]::ReadAllBytes($file))) -ne $meta.sha256){throw 'Backup verification failed.'}
 Say "Backup: $mp"
 Say ("Proposed change: only offset 0x0E, 0x{0:X2} -> 0x{1:X2}. Firmware API rewrites full variable." -f $snap.Data[14],$target)
 if((Read-Host 'Copy backup to another device; confirm physical recovery access and accept boot failure risk. Type WRITE') -cne 'WRITE'){Say 'Cancelled. No write.';return}
 [AcerNvramV1]::WriteOne($snap,$target)
 Say 'Write and full immediate readback verified. Reboot manually; run -Action Verify. Actual wake is not verified.'
} catch { Say ('STOP: '+$_.Exception.ToString()); throw }
