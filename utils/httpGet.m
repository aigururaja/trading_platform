function [response, status] = httpGet(url, headers, options)
% HTTPGET Perform HTTP GET request with retry logic
%
% Description:
%   Sends an HTTP GET request to the specified URL with configurable
%   retry logic, timeout, and custom headers.
%
% Inputs:
%   url     - char, the URL to request
%   headers - (optional) N-by-2 cell array of header name-value pairs
%             e.g. {'Authorization','Bearer xyz'; 'Accept','application/json'}
%   options - (optional) struct with fields:
%     .maxRetries  - int, max retry attempts (default: 3)
%     .retryDelay  - double, base seconds between retries (default: 1.0)
%     .timeout     - double, request timeout in seconds (default: 30)
%     .contentType - char, response content type (default: 'auto')
%
% Outputs:
%   response - decoded response body (struct for JSON, char otherwise)
%   status   - struct with .code (int), .ok (logical), .message (char),
%              .attempts (int)
%
% Example:
%   [resp, st] = httpGet('https://api.example.com/data');
%   [resp, st] = httpGet(url, {'Authorization','Bearer xyz'}, struct('maxRetries',5));

    if nargin < 2 || isempty(headers), headers = {}; end
    if nargin < 3 || isempty(options), options = struct(); end

    maxRetries  = getOpt(options, 'maxRetries', 3);
    retryDelay  = getOpt(options, 'retryDelay', 1.0);
    timeout     = getOpt(options, 'timeout', 30);
    contentType = getOpt(options, 'contentType', 'auto');

    webopts = weboptions('Timeout', timeout);
    if ~strcmp(contentType, 'auto')
        webopts.ContentType = contentType;
    end
    if ~isempty(headers) && size(headers, 2) == 2
        webopts.HeaderFields = headers;
    end

    response = '';
    status = struct('code', 0, 'ok', false, 'message', '', 'attempts', 0);

    for attempt = 1:maxRetries
        status.attempts = attempt;
        try
            response = webread(url, webopts);
            status.code = 200;
            status.ok = true;
            status.message = 'OK';
            return;
        catch ME
            status.code = 0;
            status.ok = false;
            status.message = ME.message;
            if attempt < maxRetries
                pause(retryDelay * attempt);  % linear backoff
            end
        end
    end
end

function val = getOpt(opts, name, default)
    if isfield(opts, name)
        val = opts.(name);
    else
        val = default;
    end
end
