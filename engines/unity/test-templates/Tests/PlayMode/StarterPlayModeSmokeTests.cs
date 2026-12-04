using System.Collections;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.TestTools;

namespace Game.PlayMode.Tests
{
    public class StarterPlayModeSmokeTests
    {
        [UnityTest]
        public IEnumerator TimeAdvancesAtLeastOneFrame()
        {
            var start = Time.frameCount;
            yield return null;
            Assert.Greater(Time.frameCount, start);
        }
    }
}
