#!/usr/bin/env nextflow

/*
 * Bayesian surface-wave tomography of the Auckland volcanic field, see workflows/volcano.nf.
 * Use --entry <INV2D|MERGE2D|MAKE_GRID|INV1D> to start at any step.
 */

include { VOLCANO }    from './workflows/volcano'
include { checkParams } from './subworkflows/local/utils_volcano/main'

workflow {
    main:
    checkParams()
    VOLCANO()
}
