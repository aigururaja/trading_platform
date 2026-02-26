function [response, status] = httpPost(url, body, headers, options)
% HTTPPOST Perform HTTP POST request with retry logic
%
% Description:
%   Sends an HTTP POST request with a JSON body, configurable retry
%   logic, timeout, and custom headers.
%
% Inputs:
%   url     - char, the URL to request
%   body    - struct or char, request body (struct is auto-encoded to JSON)
%   headers - (optional) N-by-2 cell array of header name-value pairs
%   options - (optional) struct with fields:
%     .maxRetries  - int, max retry attempts (default: 3)
%     .retryDelay  - double, base seconds between retries (default: 1.0)
%     .timeout     - double, request timeout in seconds (default: 30)
%
% Outputs:
%   response - decoded response body
%   status   - struct with .code (int), .ok (logical), .message (char),
%              .attempts (int)
%
% Example:
%   [resp, st] = httpPost('https://api.example.com/orders', struct('qty',10));

    if nargin < 3 || isempty(headers), headers = {}; end
    if nargin < 4 || isempty(options), options = struct(); end

    maxRetries = getOpt(options, 'maxRetries', 3);
    retryDelay = getOpt(options, 'retryDelay', 1.0);
    timeout    = getOpt(options, 'timeout', 30);

    webopts = weboptions(...
        'Timeout', timeout, ...
        'MediaType', 'application/json', ...
        'RequestMethod', 'post');
    if ~isempty(headers) && size(headers, 2) == 2
        webopts.HeaderFields = headers;
    end

    % Encode body to JSON if struct
    if isstruct(body)
        bodyData = jsonencode(body);
    else
        bodyData = body;
    end

    response = '';
    status = struct('code', 0, 'ok', false, 'message', '', 'attempts', 0);

    for attempt = 1:maxRetries
        status.attempts = attempt;
        try
            response = webwrite(url, bodyData, webopts);
            status.code = 200;
            status.ok = true;
            status.message = 'OK';
            return;
        catch ME
            status.code = 0;
            status.ok = false;
            status.message = ME.message;
            if attempt < maxRetries
                pause(retryDelay * attempt);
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
