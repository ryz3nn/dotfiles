{ ... }:
{
	imports = [
		./hardware-configuration.nix
		../../modules/shared.nix	
		../../modules/gpt.nix	
		../../modules/niri.nix	
		../../modules/dm.nix	
		../../modules/cron.nix	
		../../modules/amdgpu.nix	
		../../modules/obs.nix	
		../../modules/secure-boot.nix
	];
	
	networking.hostName = "amd-pc";
	system.stateVersion = "26.05";
}
