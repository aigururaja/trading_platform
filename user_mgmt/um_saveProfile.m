function success = um_saveProfile(profile)
% UM_SAVEPROFILE Save a user profile to disk
%
% Description:
%   Saves the profile struct as a .mat file in the profiles/ directory.
%   Creates the directory if it does not exist.
%
% Inputs:
%   profile - struct, a profile created by um_createProfile
%
% Outputs:
%   success - logical, true if save succeeded
%
% Example:
%   p = um_createProfile('john', 'trainer');
%   um_saveProfile(p);

    cfg = config();
    profileDir = fullfile(cfg.projectRoot, 'profiles');
    if ~exist(profileDir, 'dir')
        mkdir(profileDir);
    end

    profile.updatedAt = datestr(now, 'yyyy-mm-dd HH:MM:SS');

    filePath = fullfile(profileDir, [profile.username '.mat']);
    try
        save(filePath, 'profile');
        success = true;
    catch ME
        warning('um_saveProfile:saveFailed', 'Failed to save profile: %s', ME.message);
        success = false;
    end
end
