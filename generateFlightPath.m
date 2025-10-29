function flightPath = generateFlightPath(parkingArea, config)
%% generateFlightPath - Generates initial flight path (will be dynamically updated)
% Input: parkingArea - parking area structure
%        config - configuration structure
% Output: flightPath - Initial waypoints [x, y, z]

    % Get parking area dimensions
    maxX = parkingArea.dimensions(1);
    maxY = parkingArea.dimensions(2);
    altitude = config.cruiseAltitude;
    
    % Calculate camera coverage at cruise altitude (adjusted for wind)
    fovRadians = deg2rad(config.cameraFOV);
    coverageWidth = 2 * altitude * tan(fovRadians/2);
    
    % Adjust for wind - if strong wind, reduce coverage overlap for stability
    if config.weather.windSpeed > 5
        effectiveOverlap = config.coverageOverlap * 0.7;
    else
        effectiveOverlap = config.coverageOverlap;
    end
    
    scanSpacing = coverageWidth * (1 - effectiveOverlap);
    
    % Generate initial waypoints based on path type
    if strcmp(config.pathType, 'adaptive')
        % Start with a basic grid, will be adapted during flight
        flightPath = generateAdaptiveInitialPath(maxX, maxY, altitude, scanSpacing);
    elseif strcmp(config.pathType, 'serpentine')
        flightPath = generateSerpentinePath(maxX, maxY, altitude, scanSpacing);
    else
        flightPath = generateSpiralPath(maxX, maxY, altitude, scanSpacing);
    end
    
    % Add starting position (takeoff point)
    startPoint = [maxX/2, maxY/2, 0];
    
    % Add transition to first waypoint at altitude
    firstWaypoint = [flightPath(1, 1), flightPath(1, 2), altitude];
    
    % Complete path: start -> first waypoint -> scan path
    flightPath = [startPoint; firstWaypoint; flightPath];
    
    fprintf('  Path type: %s\n', config.pathType);
    fprintf('  Scan spacing: %.2f m (adjusted for wind)\n', scanSpacing);
    fprintf('  Coverage width: %.2f m per pass\n', coverageWidth);
    fprintf('  Initial waypoints: %d\n', size(flightPath, 1));
    if strcmp(config.pathType, 'adaptive')
        fprintf('  Note: Path will adapt dynamically based on coverage\n');
    end
end

function path = generateAdaptiveInitialPath(maxX, maxY, altitude, spacing)
    % Generate initial grid of potential waypoints
    % These will be selected dynamically during flight
    
    numLinesX = ceil(maxX / spacing);
    numLinesY = ceil(maxY / spacing);
    
    path = [];
    
    % Create a grid covering the entire area
    for i = 1:numLinesX
        x = min((i - 0.5) * spacing, maxX - spacing/2);
        for j = 1:numLinesY
            y = min((j - 0.5) * spacing, maxY - spacing/2);
            path = [path; x, y, altitude];
        end
    end
    
    % Start from center for better initial coverage
    centerIdx = findNearestPoint(path, [maxX/2, maxY/2, altitude]);
    path = [path(centerIdx, :); path(1:centerIdx-1, :); path(centerIdx+1:end, :)];
end

function idx = findNearestPoint(points, target)
    distances = sqrt(sum((points - target).^2, 2));
    [~, idx] = min(distances);
end

function path = generateSerpentinePath(maxX, maxY, altitude, spacing)
    % Serpentine (boustrophedon) pattern for systematic coverage
    
    numLines = ceil(maxY / spacing);
    
    path = [];
    yPos = spacing / 2;
    direction = 1;
    
    for i = 1:numLines
        if yPos > maxY
            break;
        end
        
        if direction == 1
            path = [path; 0, yPos, altitude];
            path = [path; maxX, yPos, altitude];
        else
            path = [path; maxX, yPos, altitude];
            path = [path; 0, yPos, altitude];
        end
        
        yPos = yPos + spacing;
        direction = -direction;
    end
    
    % Return to center
    if size(path, 1) > 0
        centerPoint = [maxX/2, maxY/2, altitude];
        path = [path; centerPoint];
    end
end

function path = generateSpiralPath(maxX, maxY, altitude, spacing)
    % Spiral pattern starting from outside moving inward
    
    path = [];
    margin = spacing / 2;
    
    x0 = margin;
    y0 = margin;
    x1 = maxX - margin;
    y1 = maxY - margin;
    
    while (x1 - x0) > spacing && (y1 - y0) > spacing
        % Right edge
        path = [path; x0, y0, altitude];
        path = [path; x1, y0, altitude];
        
        % Top edge
        path = [path; x1, y1, altitude];
        
        % Left edge
        path = [path; x0, y1, altitude];
        
        % Move inward
        x0 = x0 + spacing;
        y0 = y0 + spacing;
        x1 = x1 - spacing;
        y1 = y1 - spacing;
    end
    
    % Add center point
    path = [path; maxX/2, maxY/2, altitude];
end