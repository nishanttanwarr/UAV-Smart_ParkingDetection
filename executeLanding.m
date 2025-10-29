function executeLanding(uav, uavState, config, fig)
%% executeLanding - Executes UAV landing sequence
% Input: uav - UAV model
%        uavState - current UAV state
%        config - configuration structure
%        fig - figure handles

    fprintf('  Initiating landing sequence...\n');
    
    % Move to landing position (center of parking area) if not already there
    landingPos = [uavState.position(1), uavState.position(2), config.cruiseAltitude];
    
    fprintf('  Descending to ground level...\n');
    
    currentAltitude = uavState.position(3);
    verticalSpeed = config.verticalSpeed;
    dt = config.timeStep;
    timeElapsed = 0;
    
    % Get current trajectory for updating
    trajX = get(fig.trajectory, 'XData');
    trajY = get(fig.trajectory, 'YData');
    trajZ = get(fig.trajectory, 'ZData');
    
    while currentAltitude > 0.1
        % Update altitude
        currentAltitude = currentAltitude - verticalSpeed * dt;
        if currentAltitude < 0
            currentAltitude = 0;
        end
        
        % Update UAV state
        uavState.position(3) = currentAltitude;
        uavState.velocity = [0, 0, -verticalSpeed];
        timeElapsed = timeElapsed + dt;
        
        % Update trajectory
        trajX = [trajX, uavState.position(1)];
        trajY = [trajY, uavState.position(2)];
        trajZ = [trajZ, uavState.position(3)];
        
        % Update visualization every 5 steps
        if mod(round(timeElapsed/dt), 5) == 0
            % Update UAV marker
            set(fig.uavMarker, 'XData', uavState.position(1), ...
                               'YData', uavState.position(2), ...
                               'ZData', uavState.position(3));
            
            % Update trajectory
            set(fig.trajectory, 'XData', trajX, 'YData', trajY, 'ZData', trajZ);
            
            % Update FOV (shrinking as we descend)
            if currentAltitude > 1
                fovPoints = calculateFOV(uavState.position, config.cameraFOV, 20);
                set(fig.fovIndicator, 'XData', fovPoints(:,1), ...
                                      'YData', fovPoints(:,2), ...
                                      'ZData', fovPoints(:,3));
            else
                set(fig.fovIndicator, 'XData', [], 'YData', [], 'ZData', []);
            end
            
            % Update status
            statusText = sprintf('Status: LANDING | Altitude: %.1f m | Time: %.1fs', ...
                               currentAltitude, uavState.flightTime + timeElapsed);
            annotation(fig.main, 'textbox', [0.02, 0.95, 0.5, 0.04], ...
                      'String', statusText, 'EdgeColor', 'none', ...
                      'FontSize', 11, 'FontWeight', 'bold', ...
                      'BackgroundColor', [1, 0.9, 0.8]);
            
            drawnow;
        end
        
        % Real-time pause
        if config.realTimeDisplay
            pause(dt * config.animationSpeed);
        end
    end
    
    % Ground contact
    fprintf('  Ground contact established\n');
    
    % Rotor shutdown
    fprintf('  Shutting down rotors: ');
    for i = 1:4
        fprintf('.');
        pause(0.3);
    end
    fprintf(' Complete\n');
    
    % Update camera status
    uavState.cameraActive = false;
    
    % Final status
    fprintf('  Landing complete!\n');
    fprintf('  Total flight time: %.1f seconds\n', uavState.flightTime + timeElapsed);
    fprintf('  Total distance: %.1f meters\n', uavState.distanceTraveled);
    fprintf('  Final battery level: %.1f%%\n', uavState.batteryLevel);
    
    % Final status display
    statusText = sprintf('Status: MISSION COMPLETE | Flight Time: %.0fs | Battery: %.0f%%', ...
                       uavState.flightTime + timeElapsed, uavState.batteryLevel);
    annotation(fig.main, 'textbox', [0.02, 0.95, 0.6, 0.04], ...
              'String', statusText, 'EdgeColor', 'none', ...
              'FontSize', 12, 'FontWeight', 'bold', ...
              'BackgroundColor', [0.8, 1, 0.8]);
    
    drawnow;
end

function fovPoints = calculateFOV(position, fovAngle, numPoints)
    altitude = position(3);
    if altitude < 0.5
        fovPoints = [];
        return;
    end
    
    fovRad = deg2rad(fovAngle / 2);
    radius = altitude * tan(fovRad);
    
    theta = linspace(0, 2*pi, numPoints);
    x = position(1) + radius * cos(theta);
    y = position(2) + radius * sin(theta);
    z = zeros(size(theta));
    
    fovPoints = [[x', y', z']; repmat(position, numPoints, 1)];
end