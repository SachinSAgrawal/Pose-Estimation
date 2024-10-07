# Pose Estimation

## About
Text

## Usage
Text

## Installation
1. Clone this repository or download it as a zip folder and uncompress it.
2. Open up the `.xcodeproj` file, which should automatically launch Xcode.
3. You might need to change the signing of the app from the current one.
4. Click the `Run` button near the top left of Xcode to build and install.

#### Prerequisites
Hopefully this goes without saying, but you need Xcode, which is only available on Macs.

#### Notes
Connect a physical device to run this app; the Xcode simulator won't work. <br>
The device must be either an iPhone or iPad running iOS 17.0 or newer. <br>
It must also be a Pro device because this app requires a LiDAR sensor. <br>

## SDKs
* [ARKit](https://developer.apple.com/documentation/arkit/) - Integrate hardware sensing features to produce augmented reality apps and games.
* [SceneKit](https://developer.apple.com/documentation/scenekit/) - Create 3D games and add 3D content to apps using high-level scene descriptions.
* [UIKit](https://developer.apple.com/documentation/uikit/) - Construct and manage a graphical, event-driven user interface for your iOS, iPadOS, or tvOS app.
* [Accelerate](https://developer.apple.com/documentation/accelerate) - Make large-scale mathematical computations and image calculations.
* [simd](https://developer.apple.com/swift/) - Perform computations on small vectors and matrices.

## Bugs
If you find one, feel free to open up a new issue or even better, create a pull request fixing it. 

#### Known
- [ ] If the marker is not flat or near-flat, the world origin may be rotated incorrectly.

## Contributors
Sachin Agrawal: I'm a self-taught programmer who knows many languages and I'm into app, game, and web development. For more information, check out my website or Github profile. If you would like to contact me, my email is [github@sachin.email](mailto:github@sachin.email).

## License
This package is licensed under the [MIT License](LICENSE.txt).
