function profile = um_loadProfile(username)
% UM_LOADPROFILE Load a user profile from disk
%
% Description:
%   Loads a profile .mat file from the profiles/ directory.
%
% Inputs:
%   username - char, the username to load
%
% Outputs:
%   profile - struct, the loaded profile (empty struct if not found)
%
% Example:
%   p = um_loadProfile('john');
%   if isempty(fieldnames(p)), disp('Not found'); end

    cfg = config();
    filePath = fullfile(cfg.projectRoot, 'profiles', [username '.mat']);

    if ~exist(filePath, 'file')
        error('um_loadProfile:notFound', 'Profile not found: %s', username);
    end

    data = load(filePath, 'profile');
    profile = data.profile;
end
