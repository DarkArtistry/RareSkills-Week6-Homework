// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.26;

contract Pairings {

    // G1 = (1, 2)
    uint256 constant G1X = 1;
    uint256 constant G1Y = 2;

    // The curve_order for bn128 is:
    uint256 constant curveOrder = 21888242871839275222246405745257275088548364400416034343698204186575808495617;
    uint256 constant primeFieldOrder = 21888242871839275222246405745257275088696311157297823662689037894645226208583;

    // G1 is over the base field Fp, so each coordinate is a single field element → 1 uint256 for x, 1 for y
    struct G1ECPoint {
        uint256 x;
        uint256 y;
    }

    // G2 is over the extension field Fp2 (quadratic extension), so each coordinate is a pair of field elements → 2 uint256 for x, 2 for y
    struct G2ECPoint {
        uint256 x1;
        uint256 x2;
        uint256 y1;
        uint256 y2;
    }

    G1ECPoint alpha;
    G2ECPoint beta;
    G2ECPoint delta;
    G2ECPoint gamma;

    constructor(
        G1ECPoint memory _alpha,
        G2ECPoint memory _beta,
        G2ECPoint memory _gamma,
        G2ECPoint memory _delta
    ) {
        alpha = _alpha;
        beta = _beta;
        gamma = _gamma;
        delta = _delta;
    }

    function checkPairing(G1ECPoint memory capA, G2ECPoint memory capB, G1ECPoint memory capC, uint256 x1, uint256 x2, uint256 x3) public view returns (bool) {
        // 0 == -A_1B_2 + alpha_1beta_2 + X_1gamma_2 + C_1delta_2
        // where X_1 == x_1G1 + x_2G1 + x3_G1
        G1ECPoint memory X_1 = _computeX(x1, x2, x3);
        G1ECPoint memory negA = G1ECPoint(capA.x, primeFieldOrder - capA.y);

        // The ecPairing precompile (address 0x08) accepts multiple pairs in a single call.
        // It checks: e(P_1, Q_1) * e(P_2, Q_2) * ... * e(P_n, Q_n) = 1
        // In additive notation: the result is 0. In multiplicative notation (G_T): the result is 1.
        // 1 = e(-A_1, B_2) * e(alpha_1, beta_2) * e(X_1, gamma_2) * e(C_1, delta_2)
        return _verifyPairing(negA, capB, X_1, capC);
    }

    function _computeX(uint256 x1, uint256 x2, uint256 x3) internal view returns (G1ECPoint memory) {
        G1ECPoint memory g = G1ECPoint(G1X, G1Y);
        G1ECPoint memory t1 = ecMultiply(g, x1);
        G1ECPoint memory t2 = ecMultiply(g, x2);
        G1ECPoint memory t3 = ecMultiply(g, x3);
        return ecAdd(ecAdd(t1, t2), t3);
    }

    function _verifyPairing(
        G1ECPoint memory negA, G2ECPoint memory capB,
        G1ECPoint memory X_1, G1ECPoint memory capC
    ) internal view returns (bool) {
        // Encode each (G1, G2) pair separately to avoid stack-too-deep
        bytes memory p1 = _encodePair(negA.x, negA.y, capB.x1, capB.x2, capB.y1, capB.y2);
        bytes memory p2 = _encodePair(alpha.x, alpha.y, beta.x1, beta.x2, beta.y1, beta.y2);
        bytes memory p3 = _encodePair(X_1.x, X_1.y, gamma.x1, gamma.x2, gamma.y1, gamma.y2);
        bytes memory p4 = _encodePair(capC.x, capC.y, delta.x1, delta.x2, delta.y1, delta.y2);
        bytes memory payload = bytes.concat(p1, p2, p3, p4);

        (bool ok, bytes memory data) = address(8).staticcall(payload);
        require(ok);
        return abi.decode(data, (uint256)) == 1;
    }

    function _encodePair(
        uint256 g1x, uint256 g1y,
        uint256 g2x1, uint256 g2x2, uint256 g2y1, uint256 g2y2
    ) internal pure returns (bytes memory) {
        return abi.encode(g1x, g1y, g2x1, g2x2, g2y1, g2y2);
    }

    function ecAdd(G1ECPoint memory ec1, G1ECPoint memory ec2) public view returns (G1ECPoint memory) {
        bytes memory payload = abi.encode(ec1.x, ec1.y, ec2.x, ec2.y);

        (bool ok, bytes memory answer) = address(6).staticcall(payload);

        require(ok, "Something went wrong adding");

        (uint256 x, uint256 y) = abi.decode(answer, (uint256, uint256));

        return G1ECPoint(x, y);
    }

    function ecMultiply(G1ECPoint memory ec, uint256 scalar) public view returns (G1ECPoint memory) {
        bytes memory payload = abi.encode(ec.x, ec.y, scalar);

        (bool ok, bytes memory answer) = address(7).staticcall(payload);

        require(ok, "Something went wrong multiplying");

        (uint256 x, uint256 y) = abi.decode(answer, (uint, uint));

        return G1ECPoint(x, y);
    }
}
