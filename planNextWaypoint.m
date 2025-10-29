function nextWaypoint = planNextWaypoint(uavState, parkingArea, allWaypoints, visitedWaypoints, config)
%% planNextWaypoint - Dynamically plans next waypoint based on coverage and conditions
% Input: uavState - current UAV state
%        parkingArea - parking area with detection status
%        allWaypoints - all possible waypoints
%        visitedWaypoints - waypoints already visited
%        config - configuration
% Output: nextWaypoint - next waypoint to visit [x, y, z]

    if ~config.dynamicReplanning
        % If not using dynamic replanning, return next in sequence
        nextIdx = size(visitedWaypoints, 1) + 1;
        if nextIdx <= size(allWaypoints, 1)
            nextWaypoint = allWaypoints(nextIdx, :);
        else
            nextWaypoint = [];
        end
        return;
    end
    
    % Calculate unscanned areas
    unscannedMask = isnan(parkingArea.detectedOccupancy);
    
    % If all scanned, return empty (mission complete)
    if sum(unscannedMask(:)) == 0
        nextWaypoint = [];
        return;
    end
    
    % Find unvisited waypoints
    remainingWaypoints = [];
    for i = 1:size(allWaypoints, 1)
        if ~ismember(allWaypoints(i, :), visitedWaypoints, 'rows')
            remainingWaypoints = [remainingWaypoints; allWaypoints(i, :)];
        end
    end
    
    if isempty(remainingWaypoints)
        nextWaypoint = [];
        return;
    end
    
    % Score each remaining waypoint
    scores = zeros(size(remainingWaypoints, 1), 1);
    
    for i = 1:size(remainingWaypoints, 1)
        wp = remainingWaypoints(i, :);
        
        % Factor 1: Distance (prefer closer waypoints)
        distance = norm(uavState.position - wp);
        distanceScore = 1 / (1 + distance/10); % Normalize
        
        % Factor 2: Unscanned area coverage at this waypoint
        coverageScore = calculateCoverageScore(wp, parkingArea, config);
        
        % Factor 3: Wind direction (prefer flying into the wind when possible)
        windScore = calculateWindScore(uavState.position, wp, config);
        
        % Factor 4: Battery efficiency (prefer paths that conserve battery)
        batteryScore = calculateBatteryScore(distance, uavState.batteryLevel);
        
        % Weighted combination
        scores(i) = 0.3 * distanceScore + ...
                    0.4 * coverageScore + ...
                    0.2 * windScore + ...
                    0.1 * batteryScore;
    end
    
    % Select waypoint with highest score
    [~, bestIdx] = max(scores);
    nextWaypoint = remainingWaypoints(bestIdx, :);
end

function score = calculateCoverageScore(waypoint, parkingArea, config)
    % Calculate how much unscanned area would be covered from this waypoint
    
    altitude = waypoint(3);
    fovRadians = deg2rad(config.cameraFOV);
    fovRadius = altitude * tan(fovRadians / 2);
    
    unscannedCount = 0;
    totalInFOV = 0;
    
    for row = 1:config.parkingRows
        for col = 1:config.parkingCols
            slotPos = squeeze(parkingArea.slotPositions(row, col, :));
            distance = norm([waypoint(1) - slotPos(1), waypoint(2) - slotPos(2)]);
            
            if distance <= fovRadius
                totalInFOV = totalInFOV + 1;
                if isnan(parkingArea.detectedOccupancy(row, col))
                    unscannedCount = unscannedCount + 1;
                end
            end
        end
    end
    
    if totalInFOV > 0
        score = unscannedCount / totalInFOV;
    else
        score = 0;
    end
end

function score = calculateWindScore(currentPos, targetPos, config)
    % Calculate score based on wind direction
    % Flying perpendicular to wind is better than directly against it
    
    windSpeed = config.weather.windSpeed;
    windDir = deg2rad(config.weather.windDirection);
    
    % Direction vector from current to target
    flightDir = targetPos - currentPos;
    if norm(flightDir(1:2)) < 0.1
        score = 0.5;
        return;
    end
    
    flightAngle = atan2(flightDir(2), flightDir(1));
    
    % Calculate relative angle to wind
    relativeAngle = abs(wrapToPi(flightAngle - windDir));
    
    % Prefer perpendicular to wind (90 degrees)
    % Score is highest at 90 degrees, lowest at 0 and 180
    optimalAngle = pi/2;
    angleDiff = abs(relativeAngle - optimalAngle);
    
    % Normalize score (1.0 at perpendicular, 0.5 at parallel or opposite)
    score = 1 - (angleDiff / optimalAngle) * 0.5;
    
    % Reduce score if wind is too strong
    if windSpeed > 7
        score = score * 0.7;
    end
end

function score = calculateBatteryScore(distance, batteryLevel)
    % Calculate score based on battery efficiency
    
    if batteryLevel < 20
        % Critical battery - heavily favor short distances
        score = 1 / (1 + distance/5);
    elseif batteryLevel < 40
        % Low battery - prefer shorter distances
        score = 1 / (1 + distance/10);
    else
        % Good battery - distance less important
        score = 1 / (1 + distance/20);
    end
end