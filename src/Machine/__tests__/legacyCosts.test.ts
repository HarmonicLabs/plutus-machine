import { defaultV1Costs, defaultV2Costs } from "@harmoniclabs/cardano-costmodels-ts";
import { parseUPLCText, UPLCBuiltinTag } from "@harmoniclabs/uplc";
import { Machine } from "../Machine";
import { costModelV1ToBuiltinCosts, costModelV2ToBuiltinCosts } from "../BuiltinCosts";

const cost = ( handler: any, tag: UPLCBuiltinTag, x: bigint, y: bigint ) =>
    ( handler( tag ) as any ).cpu.at( x, y ) as bigint;
const memory = ( handler: any, tag: UPLCBuiltinTag, x: bigint, y: bigint ) =>
    ( handler( tag ) as any ).mem.at( x, y ) as bigint;

describe("legacy V1/V2 integer costs", () => {
    test("protocol 10 keeps the language's division parameters, not the V3 defaults", () => {
        for( const handler of [ costModelV1ToBuiltinCosts( defaultV1Costs, 10 ), costModelV2ToBuiltinCosts( defaultV2Costs, 10 ) ] )
        {
            expect( cost( handler, UPLCBuiltinTag.divideInteger, 1n, 2n ) ).toBe( 196500n );
            expect( cost( handler, UPLCBuiltinTag.divideInteger, 1n, 1n ) ).toBe( 453460n );
            expect( cost( handler, UPLCBuiltinTag.divideInteger, 2n, 1n ) ).toBe( 453680n );
            expect( memory( handler, UPLCBuiltinTag.modInteger, 1n, 2n ) ).toBe( 1n );
            expect( cost( handler, UPLCBuiltinTag.multiplyInteger, 1n, 2n ) ).toBe( 69522n + 11687n * 2n );
        }
    });

    test("protocol 11 costs divide and mod above/below the diagonal with those same parameters", () => {
        const handler = costModelV2ToBuiltinCosts( defaultV2Costs, 11 );
        expect( cost( handler, UPLCBuiltinTag.divideInteger, 1n, 2n ) ).toBe( 453680n );
        expect( cost( handler, UPLCBuiltinTag.divideInteger, 2n, 1n ) ).toBe( 453680n );
        expect( cost( handler, UPLCBuiltinTag.modInteger, 1n, 2n ) ).toBe( 453680n );
        expect( cost( handler, UPLCBuiltinTag.quotientInteger, 1n, 2n ) ).toBe( 196500n );
        expect( memory( handler, UPLCBuiltinTag.modInteger, 1n, 2n ) ).toBe( 2n );
        expect( memory( handler, UPLCBuiltinTag.remainderInteger, 1n, 2n ) ).toBe( 2n );
        expect( memory( handler, UPLCBuiltinTag.quotientInteger, 1n, 2n ) ).toBe( 1n );
    });

    test("before protocol 9 multiplyInteger adds sizes and verifyEd25519Signature costs the signature", () => {
        const pv8 = costModelV1ToBuiltinCosts( defaultV1Costs, 8 );
        expect( cost( pv8, UPLCBuiltinTag.multiplyInteger, 1n, 2n ) ).toBe( 69522n + 11687n * 3n );
        const verify8 = ( pv8( UPLCBuiltinTag.verifyEd25519Signature ) as any ).cpu;
        const verify10 = ( costModelV1ToBuiltinCosts( defaultV1Costs, 10 )( UPLCBuiltinTag.verifyEd25519Signature ) as any ).cpu;
        // ( key, message, signature ): variant A costs the third argument, from version 9 the second
        expect( verify8.at( 1n, 2n, 1n ) ).toBe( 9462713n + 1021n * 1n );
        expect( verify10.at( 1n, 2n, 1n ) ).toBe( 9462713n + 1021n * 2n );
        expect( verify8.at( 1n, 1n, 2n ) ).toBe( 9462713n + 1021n * 2n );
        expect( verify10.at( 1n, 1n, 2n ) ).toBe( 9462713n + 1021n * 1n );
    });
});

test("V1/V2 machine steps are the current protocol's 16000/100", () => {
    const machine = new Machine( defaultV2Costs ) as any;
    expect( machine.machineCosts[ 6 ].cpu ).toBe( 16000n );
    expect( machine.machineCosts[ 8 ].cpu ).toBe( 16000n );
    expect( machine.machineCosts[ 9 ].cpu ).toBe( 16000n );
});

test("maxBudget caps a builtin step and the wall clock", () => {
    const term = parseUPLCText("(program 1.1.0 [ [ (builtin multiplyInteger) (con integer 6) ] (con integer 6) ])");
    const machine = new Machine( defaultV2Costs );

    machine.maxBudget = { cpu: 1n << 62n, mem: 1n << 62n, maxStepCpu: 1n };
    let err: any;
    try { machine.eval( term ); } catch( e ) { err = e; }
    expect( err?.timedOut ).toBe( true );
    expect( err?.stepTooLarge ).toBe( true );

    machine.maxBudget = { cpu: 1n << 62n, mem: 1n << 62n, deadlineMs: Date.now() - 1 };
    err = undefined;
    try { machine.eval( term ); } catch( e ) { err = e; }
    expect( err?.timedOut ).toBe( true );
    expect( err?.stepTooLarge ).toBeUndefined();

    machine.maxBudget = { cpu: 100n, mem: 1n << 62n };
    err = undefined;
    try { machine.eval( term ); } catch( e ) { err = e; }
    expect( err?.budgetExceeded ).toBe( true );
    expect( err?.budgetSpent.cpu ).toBeGreaterThanOrEqual( 100n );
});
