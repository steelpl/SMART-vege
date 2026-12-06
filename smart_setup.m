function smart_setup()
%SMART_SETUP Add the SMART LAI pipeline folders to the MATLAB path.
%   Run once per session from any folder: run('<repo>/smart_setup.m') or,
%   with the repo root on the path, smart_setup.
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root, 'config'), fullfile(root, 'src'), fullfile(root, 'utils'));
end
