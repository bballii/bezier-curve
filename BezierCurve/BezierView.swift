//
//  BezierView.swift
//  BezierCurve
//
//  Created by Baldeep on 16/12/25.
//

import UIKit
import QuartzCore
import CoreMotion

class BezierView: UIView {
    
    private var displayLink: CADisplayLink?
    private var motionManager: CMMotionManager?
    
    private var p1Position: CGPoint = CGPoint(x: 0, y: 0)
    private var p1Velocity: CGPoint = CGPoint(x: 0, y: 0)
    private var p1Target: CGPoint = CGPoint(x: 0, y: 0)
    
    private var p2Position: CGPoint = CGPoint(x: 0, y: 0)
    private var p2Velocity: CGPoint = CGPoint(x: 0, y: 0)
    private var p2Target: CGPoint = CGPoint(x: 0, y: 0)
    
    private var touchTarget: CGPoint = CGPoint(x: 0, y: 0)
    private var hasTouchTarget: Bool = false
    
    private let k: CGFloat = 10.0
    private let damping: CGFloat = 6.0
    private let dt: CGFloat = 1.0 / 60.0
    private let maxVelocity: CGFloat = 500.0
    private let stopThreshold: CGFloat = 0.5
    private let gyroSensitivity: CGFloat = 20.0
    
    override func didMoveToWindow() {
        super.didMoveToWindow()
        
        if window != nil {
            displayLink = CADisplayLink(target: self, selector: #selector(displayLinkTick))
            displayLink?.add(to: .main, forMode: .default)
            startMotionUpdates()
        } else {
            displayLink?.invalidate()
            displayLink = nil
            stopMotionUpdates()
        }
    }
    
    @objc private func displayLinkTick() {
        updateP1Spring()
        updateP2Spring()
        setNeedsDisplay()
    }
    
    private func updateP1Spring() {
        // Spring physics: acceleration = -k * (position - target) - damping * velocity
        let displacement = CGPoint(x: p1Position.x - p1Target.x, y: p1Position.y - p1Target.y)
        let distance = sqrt(displacement.x * displacement.x + displacement.y * displacement.y)
        let speed = sqrt(p1Velocity.x * p1Velocity.x + p1Velocity.y * p1Velocity.y)
        
        // Stop jitter when very close to target and moving slowly
        if distance < stopThreshold && speed < stopThreshold {
            p1Velocity = CGPoint(x: 0, y: 0)
            p1Position = p1Target
            return
        }
        
        let springForce = CGPoint(x: -k * displacement.x, y: -k * displacement.y)
        let dampingForce = CGPoint(x: -damping * p1Velocity.x, y: -damping * p1Velocity.y)
        let acceleration = CGPoint(x: springForce.x + dampingForce.x, y: springForce.y + dampingForce.y)
        
        p1Velocity.x += acceleration.x * dt
        p1Velocity.y += acceleration.y * dt
        
        // Clamp velocity to prevent it from getting too large
        let currentSpeed = sqrt(p1Velocity.x * p1Velocity.x + p1Velocity.y * p1Velocity.y)
        if currentSpeed > maxVelocity {
            let scale = maxVelocity / currentSpeed
            p1Velocity.x *= scale
            p1Velocity.y *= scale
        }
        
        p1Position.x += p1Velocity.x * dt
        p1Position.y += p1Velocity.y * dt
    }
    
    private func updateP2Spring() {
        let displacement = CGPoint(x: p2Position.x - p2Target.x, y: p2Position.y - p2Target.y)
        let distance = sqrt(displacement.x * displacement.x + displacement.y * displacement.y)
        let speed = sqrt(p2Velocity.x * p2Velocity.x + p2Velocity.y * p2Velocity.y)
        
        // Stop jitter when very close to target and moving slowly
        if distance < stopThreshold && speed < stopThreshold {
            p2Velocity = CGPoint(x: 0, y: 0)
            p2Position = p2Target
            return
        }
        
        let springForce = CGPoint(x: -k * displacement.x, y: -k * displacement.y)
        let dampingForce = CGPoint(x: -damping * p2Velocity.x, y: -damping * p2Velocity.y)
        let acceleration = CGPoint(x: springForce.x + dampingForce.x, y: springForce.y + dampingForce.y)
        
        p2Velocity.x += acceleration.x * dt
        p2Velocity.y += acceleration.y * dt
        
        // Clamp velocity to prevent it from getting too large
        let currentSpeed = sqrt(p2Velocity.x * p2Velocity.x + p2Velocity.y * p2Velocity.y)
        if currentSpeed > maxVelocity {
            let scale = maxVelocity / currentSpeed
            p2Velocity.x *= scale
            p2Velocity.y *= scale
        }
        
        p2Position.x += p2Velocity.x * dt
        p2Position.y += p2Velocity.y * dt
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        updateTargets(from: touch.location(in: self))
    }
    
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        updateTargets(from: touch.location(in: self))
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        updateTargets(from: touch.location(in: self))
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        if p1Position.x == 0 && p1Position.y == 0 {
            p1Position = CGPoint(x: bounds.width * 0.3, y: bounds.height * 0.2)
            p1Target = p1Position
        }
        
        if p2Position.x == 0 && p2Position.y == 0 {
            p2Position = CGPoint(x: bounds.width * 0.7, y: bounds.height * 0.8)
            p2Target = p2Position
        }
        
        if !hasTouchTarget {
            touchTarget = CGPoint(x: bounds.width * 0.3, y: bounds.height * 0.2)
            hasTouchTarget = true
            combineInputs()
        }
    }
    
    private func updateTargets(from touchLocation: CGPoint) {
        touchTarget = touchLocation
        hasTouchTarget = true
        combineInputs()
    }
    
    private func combineInputs() {
        // Final target = touchTarget + gyroOffset
        // finalTarget.x = touchTarget.x + roll * sensitivity
        // finalTarget.y = touchTarget.y + pitch * sensitivity
        var finalTarget = touchTarget
        
        if let motion = motionManager?.deviceMotion {
            let roll = CGFloat(motion.attitude.roll)
            let pitch = CGFloat(motion.attitude.pitch)
            
            finalTarget.x += roll * gyroSensitivity
            finalTarget.y += pitch * gyroSensitivity
        }
        
        // Clamp to screen bounds
        finalTarget.x = max(0, min(bounds.width, finalTarget.x))
        finalTarget.y = max(0, min(bounds.height, finalTarget.y))
        
        p1Target = finalTarget
        
        // P2 mirrors P1 vertically around screen center
        let centerY = bounds.height / 2.0
        let mirroredY = 2.0 * centerY - finalTarget.y
        p2Target = CGPoint(x: finalTarget.x, y: mirroredY)
    }
    
    private func startMotionUpdates() {
        motionManager = CMMotionManager()
        guard let motionManager = motionManager else { return }
        
        if motionManager.isDeviceMotionAvailable {
            motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
            motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
                guard let self = self, let motion = motion else { return }
                
                if self.hasTouchTarget {
                    self.combineInputs()
                }
            }
        }
    }
    
    private func stopMotionUpdates() {
        motionManager?.stopDeviceMotionUpdates()
        motionManager = nil
    }
    
    private func computeTangent(t: CGFloat, P0: CGPoint, P1: CGPoint, P2: CGPoint, P3: CGPoint) -> CGPoint {
        let oneMinusT = 1 - t
        let oneMinusTSquared = oneMinusT * oneMinusT
        let tSquared = t * t
        
        let p1MinusP0 = CGPoint(x: P1.x - P0.x, y: P1.y - P0.y)
        let p2MinusP1 = CGPoint(x: P2.x - P1.x, y: P2.y - P1.y)
        let p3MinusP2 = CGPoint(x: P3.x - P2.x, y: P3.y - P2.y)
        
        let term1 = CGPoint(x: 3 * oneMinusTSquared * p1MinusP0.x, y: 3 * oneMinusTSquared * p1MinusP0.y)
        let term2 = CGPoint(x: 6 * oneMinusT * t * p2MinusP1.x, y: 6 * oneMinusT * t * p2MinusP1.y)
        let term3 = CGPoint(x: 3 * tSquared * p3MinusP2.x, y: 3 * tSquared * p3MinusP2.y)
        
        let tangent = CGPoint(x: term1.x + term2.x + term3.x, y: term1.y + term2.y + term3.y)
        return tangent
    }
    
    private func normalize(_ vector: CGPoint) -> CGPoint {
        let magnitude = sqrt(vector.x * vector.x + vector.y * vector.y)
        if magnitude > 0.0001 {
            return CGPoint(x: vector.x / magnitude, y: vector.y / magnitude)
        }
        return CGPoint(x: 0, y: 0)
    }
    
    private func computeBezierPoint(t: CGFloat, P0: CGPoint, P1: CGPoint, P2: CGPoint, P3: CGPoint) -> CGPoint {
        // Bézier curve: B(t) = (1-t)³ P0 + 3(1-t)² t P1 + 3(1-t) t² P2 + t³ P3
        let oneMinusT = 1 - t
        let oneMinusTSquared = oneMinusT * oneMinusT
        let oneMinusTCubed = oneMinusTSquared * oneMinusT
        
        let tSquared = t * t
        let tCubed = tSquared * t
        
        let x = oneMinusTCubed * P0.x
            + 3 * oneMinusTSquared * t * P1.x
            + 3 * oneMinusT * tSquared * P2.x
            + tCubed * P3.x
        
        let y = oneMinusTCubed * P0.y
            + 3 * oneMinusTSquared * t * P1.y
            + 3 * oneMinusT * tSquared * P2.y
            + tCubed * P3.y
        
        return CGPoint(x: x, y: y)
    }
    
    private func drawTangents(context: CGContext, P0: CGPoint, P1: CGPoint, P2: CGPoint, P3: CGPoint) {
        let tangentLength: CGFloat = 20.0
        
        context.setStrokeColor(UIColor.green.cgColor)
        context.setLineWidth(2.0)
        
        for t: CGFloat in stride(from: 0.1, through: 0.9, by: 0.1) {
            let curvePoint = computeBezierPoint(t: t, P0: P0, P1: P1, P2: P2, P3: P3)
            let tangent = computeTangent(t: t, P0: P0, P1: P1, P2: P2, P3: P3)
            let normalizedTangent = normalize(tangent)
            
            let endPoint = CGPoint(
                x: curvePoint.x + normalizedTangent.x * tangentLength,
                y: curvePoint.y + normalizedTangent.y * tangentLength
            )
            
            context.move(to: curvePoint)
            context.addLine(to: endPoint)
            context.strokePath()
        }
    }
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        
        let P0 = CGPoint(x: rect.width * 0.1, y: rect.height * 0.5)
        let P1 = p1Position
        let P2 = p2Position
        let P3 = CGPoint(x: rect.width * 0.9, y: rect.height * 0.5)
        
        context.setStrokeColor(UIColor.systemBlue.cgColor)
        context.setLineWidth(3.0)
        
        var previousPoint: CGPoint?
        
        for t: CGFloat in stride(from: 0, through: 1, by: 0.01) {
            let currentPoint = computeBezierPoint(t: t, P0: P0, P1: P1, P2: P2, P3: P3)
            
            if let prev = previousPoint {
                context.move(to: prev)
                context.addLine(to: currentPoint)
                context.strokePath()
            }
            
            previousPoint = currentPoint
        }
        
        drawTangents(context: context, P0: P0, P1: P1, P2: P2, P3: P3)
        
        let pointSize: CGFloat = 8.0
        let halfSize = pointSize / 2.0
        
        context.setFillColor(UIColor.gray.cgColor)
        context.fillEllipse(in: CGRect(x: P0.x - halfSize, y: P0.y - halfSize, width: pointSize, height: pointSize))
        context.fillEllipse(in: CGRect(x: P3.x - halfSize, y: P3.y - halfSize, width: pointSize, height: pointSize))
        
        context.setFillColor(UIColor.red.cgColor)
        context.fillEllipse(in: CGRect(x: P1.x - halfSize, y: P1.y - halfSize, width: pointSize, height: pointSize))
        context.fillEllipse(in: CGRect(x: P2.x - halfSize, y: P2.y - halfSize, width: pointSize, height: pointSize))
    }
}

